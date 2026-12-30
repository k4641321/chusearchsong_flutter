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
  /// [difficulties] 0..14 = basic, advanced, expert, master, ultima, worldsEnd,
  /// recent, home, playerData, collection, nameplate, mapIcon, trophy, playlog,
  /// courseList（段位认定）。
  Future<Map<String, String>> fetchChunithmScores(
    String authUrl, {
    List<int>? difficulties,
  }) async {
    _validateAuthUrl(authUrl, 'chunithm');
    final result = <String, String>{};
    final diffs = difficulties ?? const [0, 1, 2, 3, 4, 5, 6, 7, 8];
    authUrl = authUrl.replaceFirst('http://', 'https://');
    final first = await _getFollowing(authUrl);
    _assertNotErrorPage(first.body, 'chunithm 授权链接');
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
      _assertNotErrorPage(page.body, name);
      result[name] = page.body;
    }
    return result;
  }

  /// 抓取舞萌页面。返回 { 页面名: HTML }。
  ///
  /// [difficulties] 0..10 = Basic, Advanced, Expert, Master, Re:Master, utage,
  /// friendCode, collection, nameplate, frame, record。
  ///
  /// 最佳成绩 0..4 使用 musicSort 筛选页
  /// （search=V&sort=1&playCheck=on，保持筛选条件不变以保证曲目解析准确），
  /// 宴会场 5 使用 musicGenre 的 diff=10。
  Future<Map<String, String>> fetchMaimaiScores(
    String authUrl, {
    List<int>? difficulties,
  }) async {
    _validateAuthUrl(authUrl, 'maimai');
    final result = <String, String>{};
    final diffs = difficulties ?? const [0, 1, 2, 3, 4, 5, 6];
    authUrl = authUrl.replaceFirst('http://', 'https://');
    await _getFollowing(authUrl);
    final home = await _getFollowing('https://maimai.wahlap.com/maimai-mobile/home/');
    _assertNotErrorPage(home.body, 'maimai home');
    for (final d in diffs) {
      final (path, name) = _maimaiUrls(d);
      final page = await _getFollowing('https://maimai.wahlap.com/maimai-mobile/$path');
      _assertNotErrorPage(page.body, name);
      result[name] = page.body;
    }
    return result;
  }

  /// 逐曲抓取单曲详情页（含游玩次数 / PC 数）。
  ///
  /// `record/musicDetail/` 是通用页面：先用 POST `record/musicGenre/sendMusicDetail/`
  /// 提交 `idx`（乐曲 id）+ `genre` + `diff`（难度）+ `token` 指定曲目，
  /// 再 GET `record/musicDetail/` 渲染该曲详情。曲目三元组取自成绩列表页
  /// （basic..ultima 每曲条目里的 hidden input：`idx` / `genre` / `diff`）。
  ///
  /// 详情页一次返回该曲**所有已游玩难度**的数据（每难度一个 `.music_box` 块，
  /// 含分数/游玩次数/达成图标），因此同一 `idx` 只抓取一次，
  /// [songs] 里该曲的每个 `diff` 都映射到同一份 HTML。
  /// 返回 { '$idx-$diff': musicDetail HTML }。
  /// 每曲两次请求，曲目多时耗时较长；只传需要的曲目（如仅已有成绩的）。
  Future<Map<String, String>> fetchChunithmMusicDetails(
    String authUrl,
    List<({int idx, int genre, int diff})> songs,
  ) async {
    _validateAuthUrl(authUrl, 'chunithm');
    final result = <String, String>{};
    authUrl = authUrl.replaceFirst('http://', 'https://');
    final first = await _getFollowing(authUrl);
    _assertNotErrorPage(first.body, 'chunithm 授权链接');
    final token = _cookieValue('_t');
    // 同一曲只抓一次：详情页含所有已游玩难度。
    final fetched = <int>{};
    for (final s in songs) {
      if (!fetched.add(s.idx)) continue;
      await _post(
        'https://chunithm.wahlap.com/mobile/record/musicGenre/sendMusicDetail/',
        'idx=${s.idx}&genre=${s.genre}&diff=${s.diff}&token=$token',
      );
      final page = await _getFollowing(
        'https://chunithm.wahlap.com/mobile/record/musicDetail/',
      );
      _assertNotErrorPage(page.body, 'musicDetail(idx=${s.idx})');
      for (final t in songs) {
        if (t.idx == s.idx) {
          result['${t.idx}-${t.diff}'] = page.body;
        }
      }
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
      9: (null, 'collection', 'collection'),
      10: (null, 'collection/nameplate', 'nameplate'),
      11: (null, 'collection/mapIcon', 'mapIcon'),
      12: (null, 'collection/trophy/setMain', 'trophy'),
      13: (null, 'record/playlog', 'playlog'),
      14: (null, 'record/courseList/', 'courseList'),
    };
    return table[diff]!;
  }

  /// maimai 页面表：索引 -> (相对 maimai-mobile/ 的路径, 结果名)。
  ///
  /// 最佳成绩（musicSort 筛选条件必须保持不变，否则曲目解析不准确）。
  static (String, String) _maimaiUrls(int diff) {
    const base = 'record/musicSort/search/?search=V&sort=1&playCheck=on&diff=';
    const table = <int, (String, String)>{
      0: ('$base' 'Basic', 'Basic'),
      1: ('$base' 'Advanced', 'Advanced'),
      2: ('$base' 'Expert', 'Expert'),
      3: ('$base' 'Master', 'Master'),
      4: ('$base' 'Re:Master', 'Re:Master'),
      5: ('record/musicGenre/search/?genre=99&diff=10', 'utage'),
      6: ('friend/userFriendCode/', 'friendCode'),
      7: ('collection/', 'collection'),
      8: ('collection/nameplate/', 'nameplate'),
      9: ('collection/frame/', 'frame'),
      10: ('record/', 'record'),
    };
    return table[diff]!;
  }

  // ---- HTTP 内部实现 ----

  /// 授权链接与抓取的游戏不匹配时立即报错（舞萌链接抓中二成绩只会得到
  /// 「错误码 200002 连接时间已过期」错误页，提前失败更明确）。
  void _validateAuthUrl(String authUrl, String expected) {
    final uri = Uri.tryParse(authUrl);
    final path = uri?.path ?? authUrl;
    // 回调路径形如 /wc_auth/oauth/callback/chunithm 或 /wc_auth/oauth/callback/maimai-dx
    final m = RegExp(r'/wc_auth/oauth/callback/([a-z0-9-]+)', caseSensitive: false)
        .firstMatch(path);
    if (m == null) return; // 非标准链接（如手动构造），交由后续错误页检测兜底
    final actual = m.group(1)!.toLowerCase();
    final ok = expected == 'maimai' ? actual.contains('maimai') : actual.contains(expected);
    if (!ok) {
      final label = expected == 'maimai' ? 'maimai(舞萌)' : 'chunithm(中二)';
      final method = expected == 'maimai' ? 'fetchMaimaiScores' : 'fetchChunithmScores';
      throw IOException(
        '授权链接与抓取目标不匹配: 该 authUrl 是 $actual 的授权链接, 但 $method 需要 $label 的授权链接。'
        ' 请重新获取对应游戏的 hook 链接并完成授权',
      );
    }
  }

  /// wahlap 错误页检测：形如「错误码: 200002 连接时间已过期」。
  /// 正常成绩/收藏页面不含这些标记（已对 7 个已存样本验证）。
  void _assertNotErrorPage(String body, String pageName) {
    final m = RegExp('错误码[:：]\\s*([0-9]+)').firstMatch(body);
    if (m != null) {
      throw IOException(
        '获取 $pageName 页面失败: wahlap 返回错误码 ${m.group(1)}（会话已失效或授权链接与游戏不匹配）。'
        ' 请重新走一次授权流程(getHookUrl 后在微信打开)',
      );
    }
  }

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
