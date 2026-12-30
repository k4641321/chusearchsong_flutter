import 'dart:async';

import 'package:flutter/services.dart';

import 'wahlap_proxy_platform.dart';

/// Android 原生实现：通过 method/event channel 调用原生 VPN 劫持栈
/// （完整移植自 MaiproberPlus 的 LocalVpnService + TcpProxyServer + 捕获隧道）。
class ImplementNative extends WahlapProxyPlatform {
  static const MethodChannel _channel = MethodChannel('wahlap_proxy');
  static const EventChannel _eventChannel = EventChannel('wahlap_proxy/events');

  @override
  Future<bool> prepareProxy() async {
    return await _channel.invokeMethod<bool>('prepareVpn') ?? false;
  }

  @override
  Future<void> startProxy() async {
    await _channel.invokeMethod<void>('startVpn');
  }

  @override
  Future<void> stopProxy() async {
    await _channel.invokeMethod<void>('stopVpn');
  }

  @override
  Future<bool> isProxyRunning() async {
    return await _channel.invokeMethod<bool>('isVpnRunning') ?? false;
  }

  @override
  Future<String> getHookUrl(String type) async {
    return await _channel.invokeMethod<String>('getHookUrl', {'type': type}) ?? '';
  }

  @override
  Future<String> getAuthUrl(String type) async {
    return await _channel.invokeMethod<String>('getAuthUrl', {'type': type}) ?? '';
  }

  @override
  Future<Map<String, String>> getCookieByAuthUrl(String authUrl) async {
    final res = await _channel.invokeMethod<Map<dynamic, dynamic>>(
      'getCookieByAuthUrl',
      {'authUrl': authUrl},
    );
    return (res ?? const {}).map((k, v) => MapEntry(k.toString(), v.toString()));
  }

  @override
  Future<Map<String, String>> fetchChunithmScores(
    String authUrl, {
    List<int>? difficulties,
  }) async {
    final res = await _channel.invokeMethod<Map<dynamic, dynamic>>(
      'fetchChunithmScores',
      {
        'authUrl': authUrl,
        'difficulties': difficulties ?? const [0, 1, 2, 3, 4, 5, 6, 7, 8],
      },
    );
    return (res ?? const {}).map((k, v) => MapEntry(k.toString(), v.toString()));
  }

  @override
  Future<Map<String, String>> fetchMaimaiScores(
    String authUrl, {
    List<int>? difficulties,
  }) async {
    final res = await _channel.invokeMethod<Map<dynamic, dynamic>>(
      'fetchMaimaiScores',
      {
        'authUrl': authUrl,
        'difficulties': difficulties ?? const [0, 1, 2, 3, 4, 5, 6],
      },
    );
    return (res ?? const {}).map((k, v) => MapEntry(k.toString(), v.toString()));
  }

  @override
  Future<Map<String, String>> fetchChunithmMusicDetails(
    String authUrl,
    List<({int idx, int genre, int diff})> songs,
  ) async {
    final res = await _channel.invokeMethod<Map<dynamic, dynamic>>(
      'fetchChunithmMusicDetails',
      {
        'authUrl': authUrl,
        'idxList': songs.map((s) => s.idx).toList(),
        'genreList': songs.map((s) => s.genre).toList(),
        'diffList': songs.map((s) => s.diff).toList(),
      },
    );
    return (res ?? const {}).map((k, v) => MapEntry(k.toString(), v.toString()));
  }

  @override
  Stream<Map<String, dynamic>> get events =>
      _eventChannel.receiveBroadcastStream().map(
            (e) => Map<String, dynamic>.from(e as Map),
          );
}
