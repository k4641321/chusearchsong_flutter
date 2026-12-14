import 'dart:async';
import 'dart:io';

import 'wahlap_client.dart';

/// hook 服务器（端口 8284）+ 捕获回执页（端口 9457），移植自 MaiproberPlus 的
/// HttpServer.kt + HttpRedirectServer.kt（原 NanoHTTPD，这里用 dart:io ServerSocket）。
///
/// 路由：
/// - /auth/maimai 或 /auth/chunithm → 302 到 getAuthUrl(type)（带 no-cache 头）
/// - /0 → 302 /auth/maimai?random=毫秒时间戳（微信 webview 缓存穿透）
/// - /1 → 302 /auth/chunithm?random=毫秒时间戳
class HookServer {
  HookServer({this.onLog});

  static const int hookPort = 8284;
  static const int redirectPort = 9457;

  /// 正在 hook 的游戏类型（"maimai" / "chunithm"），null 表示空闲。
  String? hooking;

  /// hooking 置位时间；超过 [hookTimeout] 自动视为空闲，避免用户放弃登录后
  /// 后续打开 hook 链接永远只看到「查分进程已开始」。
  DateTime? _hookingSince;

  /// hooking 状态最长保持时间（用户放弃登录后自动解锁）。
  static const hookTimeout = Duration(minutes: 10);

  /// 手动清除 hooking 状态（授权已被捕获或成绩抓取完成后调用，
  /// 让用户可以立即发起下一次授权而不是永远看到「查分进程已开始」）。
  void clearHooking() {
    if (hooking != null) {
      _log('hook 状态已清除（可重新发起授权）');
    }
    hooking = null;
    _hookingSince = null;
  }

  final void Function(String log)? onLog;

  HttpServer? _hookHttp;
  HttpServer? _redirectHttp;
  bool _running = false;

  bool get isRunning => _running;

  /// 是否处于 hooking 状态（超时自动失效）。
  bool get _isHooking {
    final since = _hookingSince;
    if (hooking == null || since == null) return false;
    if (DateTime.now().difference(since) > hookTimeout) {
      // 超时自动解锁：用户大概率放弃了这次登录。
      clearHooking();
      return false;
    }
    return true;
  }

  static const String alreadyHookingBody =
      '<html><body><h1>查分进程已开始，请耐心等待</h1></body></html>';
  static const String redirectBody =
      '<html><body><h1>登录信息已获取,可关闭该窗口并请切回到更新器等待分数上传!'
      '</h1></body></html><script>alert(\'登录信息已获取,请切回到更新器等待分数上传!\');</script>';

  Future<void> start() async {
    if (_running) return;
    _hookHttp = await HttpServer.bind(InternetAddress.loopbackIPv4, hookPort);
    _redirectHttp = await HttpServer.bind(
      InternetAddress.loopbackIPv4,
      redirectPort,
    );
    _running = true;
    _hookHttp!.listen(_serveHook, onError: (Object e) => _log('hook server error: $e'));
    _redirectHttp!.listen(_serveRedirect, onError: (Object e) => _log('redirect server error: $e'));
    _log('hook 服务器已启动: 127.0.0.1:$hookPort / $redirectPort');
  }

  Future<void> stop() async {
    if (!_running) return;
    _running = false;
    hooking = null;
    await _hookHttp?.close();
    await _redirectHttp?.close();
    _hookHttp = null;
    _redirectHttp = null;
    _log('hook 服务器已停止');
  }

  Future<void> _serveHook(HttpRequest request) async {
    final path = request.uri.path;
    try {
      switch (path) {
        case '/auth/maimai':
        case '/auth/chunithm':
          final type = path == '/auth/maimai' ? 'maimai' : 'chunithm';
          if (_isHooking) {
            _respond(request, HttpStatus.accepted, alreadyHookingBody);
          } else {
            final client = WahlapClient();
            final authUrl = await client.getAuthUrl(
              type == 'maimai' ? 'maimai-dx' : 'chunithm',
            );
            // 成功拿到授权链接后才置位，失败可重试（此前先置位导致 500 后卡死）。
            hooking = type;
            _hookingSince = DateTime.now();
            _respondRedirect(request, authUrl);
          }
        case '/0':
          _respondRedirect(
            request,
            'http://127.0.0.1:$hookPort/auth/maimai?random=${DateTime.now().millisecondsSinceEpoch}',
          );
        case '/1':
          _respondRedirect(
            request,
            'http://127.0.0.1:$hookPort/auth/chunithm?random=${DateTime.now().millisecondsSinceEpoch}',
          );
        default:
          request.response.statusCode = HttpStatus.notFound;
          await request.response.close();
      }
    } catch (e) {
      _log('hook server 处理失败: $e');
      try {
        request.response.statusCode = HttpStatus.internalServerError;
        await request.response.close();
      } catch (_) {}
    }
  }

  void _serveRedirect(HttpRequest request) {
    request.response.statusCode = HttpStatus.accepted;
    request.response.headers.contentType = ContentType.html;
    request.response.write(redirectBody);
    request.response.close();
  }

  void _respondRedirect(HttpRequest request, String location) {
    final res = request.response;
    res.statusCode = HttpStatus.movedTemporarily;
    res.headers.set(HttpHeaders.locationHeader, location);
    res.headers.set('Cache-Control', 'no-cache, no-store, must-revalidate');
    res.headers.set('Pragma', 'no-cache');
    res.headers.set('Expires', '0');
    res.close();
  }

  void _respond(HttpRequest request, int status, String body) {
    final res = request.response;
    res.statusCode = status;
    res.headers.contentType = ContentType.html;
    res.write(body);
    res.close();
  }

  void _log(String msg) {
    onLog?.call(msg);
  }
}
