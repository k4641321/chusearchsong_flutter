import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// 纯 Dart 实现的华立（wahlap）客户端，移植自 MaiproberPlus 的
/// WechatRequestUtil.kt + Utils.kt（原 ktor 实现，这里用 dart:io HttpClient）。
///
/// - 模拟微信 Windows 内置浏览器 UA
/// - 完整 cookie 管理（跨域保持会话）
/// - 授权链接获取（redirect_uri https→http 降级，使 token 回跳走明文 HTTP）
class WahlapClient {
  WahlapClient() : _cookies = <String, Map<String, String>>{};

  /// 每个域名一份 cookie 表：domain -> (name -> value)
  final Map<String, Map<String, String>> _cookies;

  static const String wxWindowsUa =
      'Mozilla/5.0 (Windows NT 6.1; WOW64) AppleWebKit/537.36 (KHTML, like Gecko) '
      'Chrome/81.0.4044.138 Safari/537.36 NetType/WIFI MicroMessenger/7.0.20.1781'
      '(0x6700143B) WindowsWechat(0x6307001e)';

  static const Duration timeout = Duration(seconds: 30);

  // ---- 公共 API ----

  /// 获取授权链接。
  ///
  /// [type] 为 "maimai-dx" 或 "chunithm"。
  /// GET https://tgk-wcaime.wahlap.com/wc_auth/oauth/authorize/$type 跟随重定向，
  /// 把最终 URL 的 redirect_uri=https 降级为 http（让回跳走明文 HTTP，从而可被代理捕获）。
  Future<String> getAuthUrl(String type) async {
    final finalUrl = await _followRedirects(
      'https://tgk-wcaime.wahlap.com/wc_auth/oauth/authorize/$type',
    );
    return finalUrl.replaceFirst('redirect_uri=https', 'redirect_uri=http');
  }

  /// 用授权链接换取 maimai + tgk-wcaime 域的 cookie。
  Future<Map<String, String>> getCookieByAuthUrl(String authUrl) async {
    // 对应原版 InterceptHandler：authUrl.replace("http", "https")。
    // 抓取必须走 https：明文 80 端口会被自身代理劫持到本地回执页，拿不到 cookie。
    authUrl = authUrl.replaceFirst('http://', 'https://');
    await _getFollowing(authUrl, host: 'tgk-wcaime.wahlap.com');
    await _getFollowing('https://maimai.wahlap.com/maimai-mobile/home/');
    return _flattenCookies();
  }

  /// 抓取中二节奏成绩页面。返回 { 难度名: HTML }。
  ///
  /// [difficulties] 0..8 = basic, advanced, expert, master, ultima, worldsEnd,
  /// recent, home, playerData。
  Future<Map<String, String>> fetchChunithmScores(
    String authUrl, {
    List<int>? difficulties,
  }) async {
    final result = <String, String>{};
    final diffs = difficulties ?? const [0, 1, 2, 3, 4, 5, 6, 7, 8];
    authUrl = authUrl.replaceFirst('http://', 'https://');
    final first = await _getFollowing(authUrl);
    if (first.body.contains('错误')) {
      throw IOException('获取中二节奏成绩失败: 登录公众号失败');
    }
    final token = _cookieValue('_t');
    for (final d in diffs) {
      final (sendUrl, pageUrl, name) = _chuniUrls(d);
      if (sendUrl != null) {
        await _post(
          'https://chunithm.wahlap.com/mobile/$sendUrl',
          'genre=99&token=$token',
        );
      }
      final page = await _getFollowing('https://chunithm.wahlap.com/mobile/$pageUrl');
      result[name] = page.body;
    }
    return result;
  }

  /// 抓取舞萌成绩页面。返回 { 难度名: HTML }。
  ///
  /// [difficulties] 0..4 = Basic, Advanced, Expert, Master, Re:Master。
  Future<Map<String, String>> fetchMaimaiScores(
    String authUrl, {
    List<int>? difficulties,
  }) async {
    final result = <String, String>{};
    final diffs = difficulties ?? const [0, 1, 2, 3, 4];
    authUrl = authUrl.replaceFirst('http://', 'https://');
    await _getFollowing(authUrl);
    final home = await _getFollowing('https://maimai.wahlap.com/maimai-mobile/home/');
    if (home.body.contains('错误')) {
      throw IOException('获取舞萌成绩失败: 登录失败');
    }
    for (final d in diffs) {
      final name = _maimaiDiffName(d);
      final page = await _getFollowing(
        'https://maimai.wahlap.com/maimai-mobile/record/musicGenre/search/'
        '?genre=99&diff=$name',
      );
      result[name] = page.body;
    }
    return result;
  }

  // ---- URL 表 ----

  static (String?, String, String) _chuniUrls(int diff) {
    const table = <int, (String?, String, String)>{
      0: ('record/musicGenre/sendBasic', 'record/musicGenre/basic', 'basic'),
      1: ('record/musicGenre/sendAdvanced', 'record/musicGenre/advanced', 'advanced'),
      2: ('record/musicGenre/sendExpert', 'record/musicGenre/expert', 'expert'),
      3: ('record/musicGenre/sendMaster', 'record/musicGenre/master', 'master'),
      4: ('record/musicGenre/sendUltima', 'record/musicGenre/ultima', 'ultima'),
      5: (null, 'record/worldsEndList/', 'worldsEnd'),
      6: (null, 'home/playerData/ratingDetailRecent/', 'recent'),
      7: (null, 'home/', 'home'),
      8: (null, 'home/playerData', 'playerData'),
    };
    return table[diff]!;
  }

  static String _maimaiDiffName(int diff) {
    const names = ['Basic', 'Advanced', 'Expert', 'Master', 'Re:Master'];
    return names[diff];
  }

  // ---- HTTP 内部实现 ----

  Future<String> _followRedirects(String url) async {
    var current = url;
    for (var i = 0; i < 10; i++) {
      final res = await _request('GET', current, captureLocation: true);
      if (res.location == null) return current;
      current = _resolveUrl(current, res.location!);
    }
    return current;
  }

  /// 跟随 30x 重定向链（每跳收 cookie，等价 ktor 默认行为）。
  Future<_Response> _getFollowing(String url, {String? host}) async {
    var res = await _request('GET', url, host: host);
    var current = url;
    var hops = 0;
    while (res.location != null && hops < 10) {
      current = _resolveUrl(current, res.location!);
      res = await _request('GET', current, host: host);
      hops++;
    }
    return res;
  }

  Future<_Response> _post(String url, String body) {
    return _request('POST', url, formBody: body);
  }

  Future<_Response> _request(
    String method,
    String url, {
    String? host,
    String? formBody,
    bool captureLocation = false,
  }) async {
    final uri = Uri.parse(url);
    final client = HttpClient();
    client.connectionTimeout = timeout;
    try {
      final req = await client.openUrl(method, uri);
      // 手动管理重定向（需要捕获 location 与中间 cookie）
      req.followRedirects = false;
      _applyWahlapHeaders(req, uri, host: host, formBody: formBody != null);
      _attachCookies(req, uri);
      if (formBody != null) {
        // x-www-form-urlencoded body（值已预编码）
        req.add(formBody.codeUnits);
      }
      final res = await req.close();
      _storeCookies(uri, res);
      final body = await _readBody(res);
      final location = res.headers.value(HttpHeaders.locationHeader);
      return _Response(body, location);
    } finally {
      client.close(force: true);
    }
  }

  void _applyWahlapHeaders(
    HttpClientRequest req,
    Uri uri, {
    String? host,
    bool formBody = false,
  }) {
    req.headers.set(HttpHeaders.hostHeader, host ?? uri.host);
    req.headers.set(HttpHeaders.connectionHeader, 'keep-alive');
    req.headers.set(HttpHeaders.userAgentHeader, wxWindowsUa);
    if (formBody) {
      req.headers.set(
        HttpHeaders.contentTypeHeader,
        'application/x-www-form-urlencoded',
      );
    } else {
      req.headers.set(
        HttpHeaders.acceptHeader,
        'text/html,application/xhtml+xml,application/xml;q=0.9,image/webp,*/*;q=0.8',
      );
      req.headers.set('Upgrade-Insecure-Requests', '1');
      req.headers.set('Sec-Fetch-Site', 'none');
      req.headers.set('Sec-Fetch-Mode', 'navigate');
      req.headers.set('Sec-Fetch-User', '?1');
      req.headers.set('Sec-Fetch-Dest', 'document');
      req.headers.set('Accept-Language', 'zh-CN,zh;q=0.9,en-US;q=0.8,en;q=0.7');
    }
    // 不自动解压（dart:io 会自动加 Accept-Encoding，且自动解压 gzip）
    req.persistentConnection = false;
  }

  void _attachCookies(HttpClientRequest req, Uri uri) {
    final jar = <String, String>{};
    jar.addAll(_cookies[uri.host] ?? const {});
    jar.addAll(_cookies['.wahlap.com'] ?? const {});
    if (jar.isEmpty) return;
    final cookieHeader = jar.entries.map((e) => '${e.key}=${e.value}').join('; ');
    req.headers.set(HttpHeaders.cookieHeader, cookieHeader);
  }

  void _storeCookies(Uri uri, HttpClientResponse res) {
    final setCookies = res.headers[HttpHeaders.setCookieHeader] ?? const [];
    for (final raw in setCookies) {
      final parts = raw.split(';');
      if (parts.isEmpty) continue;
      final kv = parts.first.split('=');
      if (kv.length < 2) continue;
      final name = kv.removeAt(0);
      final value = kv.join('=');
      // 从属性里找 domain（默认当前 host）
      String domain = uri.host;
      for (final attr in parts.skip(1)) {
        final a = attr.trim().toLowerCase();
        if (a.startsWith('domain=')) {
          domain = a.substring(7);
          break;
        }
      }
      _cookies.putIfAbsent(domain, () => {});
      _cookies[domain]![name] = value;
    }
  }

  String? _cookieValue(String name) {
    for (final jar in _cookies.values) {
      final v = jar[name];
      if (v != null) return v;
    }
    return null;
  }

  Map<String, String> _flattenCookies() {
    final flat = <String, String>{};
    for (final jar in _cookies.values) {
      flat.addAll(jar);
    }
    return flat;
  }

  static Future<String> _readBody(HttpClientResponse res) async {
    final builder = StringBuffer();
    // wahlap 页面偶尔混有非 UTF-8 字节，必须容错解码（对应 Java 侧 InputStreamReader 的宽容行为）。
    const decoder = Utf8Decoder(allowMalformed: true);
    await for (final chunk in res.transform(decoder)) {
      builder.write(chunk);
    }
    return builder.toString();
  }

  static String _resolveUrl(String base, String location) {
    return Uri.parse(base).resolve(location).toString();
  }
}

class _Response {
  _Response(this.body, this.location);
  final String body;
  final String? location;
}

/// 与 java.io.IOException 对应的异常（保持 API 形状一致）。
class IOException implements Exception {
  IOException(this.message);
  final String message;
  @override
  String toString() => 'IOException: $message';
}
