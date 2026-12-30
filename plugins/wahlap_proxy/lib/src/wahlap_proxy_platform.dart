import 'dart:async';

import 'package:plugin_platform_interface/plugin_platform_interface.dart';

/// wahlap_proxy 的平台接口。
///
/// - Android：原生 VPN 劫持实现（ImplementNative）
/// - iOS/macOS：本地 hook 服务器模式
/// - Windows/Linux：系统代理劫持模式（ImplementLocal）
abstract class WahlapProxyPlatform extends PlatformInterface {
  WahlapProxyPlatform() : super(token: _token);

  static final Object _token = Object();

  static WahlapProxyPlatform _instance = _NoopImplement();

  /// 默认实现实例。
  static WahlapProxyPlatform get instance => _instance;

  static set instance(WahlapProxyPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  // ---- API ----

  Future<bool> recoverProxy() {
    // 默认无残留可恢复（Android 原生 VPN 由系统负责回收）。
    return Future.value(false);
  }

  Future<bool> prepareProxy() {
    throw UnsupportedError('当前平台不支持');
  }

  Future<void> startProxy() {
    throw UnsupportedError('当前平台不支持');
  }

  Future<void> stopProxy() {
    throw UnsupportedError('当前平台不支持');
  }

  Future<bool> isProxyRunning() {
    throw UnsupportedError('当前平台不支持');
  }

  Future<String> getHookUrl(String type) {
    throw UnsupportedError('当前平台不支持');
  }

  Future<String> getAuthUrl(String type) {
    throw UnsupportedError('当前平台不支持');
  }

  Future<Map<String, String>> getCookieByAuthUrl(String authUrl) {
    throw UnsupportedError('当前平台不支持');
  }

  Future<Map<String, String>> fetchChunithmScores(
    String authUrl, {
    List<int>? difficulties,
  }) {
    throw UnsupportedError('当前平台不支持');
  }

  Future<Map<String, String>> fetchMaimaiScores(
    String authUrl, {
    List<int>? difficulties,
  }) {
    throw UnsupportedError('当前平台不支持');
  }

  Future<Map<String, String>> fetchChunithmMusicDetails(
    String authUrl,
    List<({int idx, int genre, int diff})> songs,
  ) {
    throw UnsupportedError('当前平台不支持');
  }

  /// 事件流：{type: status|log|authUrl, data, subType}
  Stream<Map<String, dynamic>> get events {
    throw UnsupportedError('当前平台不支持');
  }
}

class _NoopImplement extends WahlapProxyPlatform {}
