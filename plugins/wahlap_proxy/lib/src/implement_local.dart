import 'dart:async';
import 'dart:io';

import 'capture_proxy.dart';
import 'wahlap_proxy_platform.dart';
import 'hook_server.dart';
import 'system_proxy.dart';
import 'wahlap_client.dart';

/// 桌面（Windows/macOS/Linux）+ iOS 本地实现。
///
/// - Windows/Linux/macOS：启动捕获代理 + 把系统 HTTP 代理指向它（等价 VPN 劫持）
/// - iOS：只启动 hook 服务器（8284），用户在浏览器打开 hook 链接完成授权
///
/// 捕获逻辑：授权链接 redirect_uri 已降级为 http，token 回跳是明文 HTTP，
/// 代理转发时命中 tgk-wcaime.wahlap.com 即捕获。
class ImplementLocal extends WahlapProxyPlatform {
  final _controller = StreamController<Map<String, dynamic>>.broadcast();

  HookServer? _hookServer;
  CaptureProxy? _captureProxy;
  bool _running = false;

  bool get useSystemProxy =>
      Platform.isWindows || Platform.isLinux || Platform.isMacOS;

  void _emit(String type, dynamic data, [String? subType]) {
    _controller.add({'type': type, 'data': data, 'subType': subType});
  }

  @override
  Future<bool> prepareProxy() async {
    // 桌面无需授权对话框；但检测系统代理设置能力
    if (useSystemProxy && !SystemProxy.isSupported) {
      return false;
    }
    return true;
  }

  @override
  Future<void> startProxy() async {
    if (_running) return;
    _running = true;

    // 1. hook 服务器（提供 /0 /1 短链入口）
    _hookServer = HookServer(onLog: (l) => _emit('log', l));
    await _hookServer!.start();

    // 2. 捕获代理（劫持明文回跳）
    _captureProxy = CaptureProxy(
      onAuthCaptured: (url) => _emit('authUrl', url),
      onLog: (l) => _emit('log', l),
    );
    await _captureProxy!.start();

    // 3. 系统代理指向捕获代理（Windows/Linux/macOS）
    if (useSystemProxy && _captureProxy!.boundPort > 0) {
      try {
        await SystemProxy.enable(_captureProxy!.boundPort);
        _emit('log', '系统代理已设置: 127.0.0.1:${_captureProxy!.boundPort}');
      } catch (e) {
        _emit('log', '系统代理设置失败: $e');
      }
    }

    _emit('status', 'running');
  }

  @override
  Future<void> stopProxy() async {
    if (!_running) return;
    _running = false;

    if (useSystemProxy) {
      try {
        await SystemProxy.disable();
      } catch (e) {
        _emit('log', '系统代理恢复失败: $e');
      }
    }
    await _captureProxy?.stop();
    await _hookServer?.stop();
    _captureProxy = null;
    _hookServer = null;
    _emit('status', 'stopped');
  }

  @override
  Future<bool> isProxyRunning() async => _running;

  @override
  Future<String> getHookUrl(String type) async {
    final n = type == 'maimai' ? '0' : '1';
    return 'http://127.0.0.1:${HookServer.hookPort}/$n';
  }

  @override
  Future<String> getAuthUrl(String type) async {
    return WahlapClient().getAuthUrl(type);
  }

  @override
  Future<Map<String, String>> getCookieByAuthUrl(String authUrl) async {
    return WahlapClient().getCookieByAuthUrl(authUrl);
  }

  @override
  Future<Map<String, String>> fetchChunithmScores(
    String authUrl, {
    List<int>? difficulties,
  }) {
    return WahlapClient().fetchChunithmScores(authUrl, difficulties: difficulties);
  }

  @override
  Future<Map<String, String>> fetchMaimaiScores(
    String authUrl, {
    List<int>? difficulties,
  }) {
    return WahlapClient().fetchMaimaiScores(authUrl, difficulties: difficulties);
  }

  @override
  Stream<Map<String, dynamic>> get events => _controller.stream;
}
