import 'dart:async';

import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform;

import 'src/wahlap_proxy_platform.dart';
import 'src/implement_local.dart';
import 'src/implement_native.dart';

export 'src/wahlap_client.dart' show WahlapClient;

/// MaiproberPlus 的代理（劫持）+ 抓取结果获取的 Flutter 插件（全平台，web 除外）。
///
/// 流程：
/// 1. [prepareProxy] 请求权限（Android 首次弹 VPN 授权对话框；桌面/iOS 恒为 true）
/// 2. [startProxy] 启动劫持：
///    - Android：本地 VPN（完整移植 MaiproberPlus）
///    - Windows/Linux/macOS：捕获代理 + 系统代理劫持
///    - iOS：本地 hook 服务器
/// 3. [getHookUrl] 拿到短链，在浏览器/微信里打开完成 wahlap OAuth 授权
/// 4. OAuth 明文 HTTP 回跳被捕获，[events] 里收到 authUrl
/// 5. 用 [fetchChunithmScores] / [fetchMaimaiScores] 拉取成绩页面 HTML
class WahlapProxy {
  WahlapProxy._();

  /// 中二节奏 (chunithm) 难度索引
  static const chuniDifficulties = <int>[0, 1, 2, 3, 4, 5, 6, 7, 8];

  /// 舞萌 (maimai) 难度索引
  static const maimaiDifficulties = <int>[0, 1, 2, 3, 4];

  static WahlapProxyPlatform get _platform =>
      WahlapProxyPlatform.instance;

  // ---- 劫持（代理）控制 ----

  /// 请求权限。Android 首次返回 false 并弹系统授权对话框（授权后再次调用返回 true）；
  /// 其余平台恒为 true。
  static Future<bool> prepareProxy() => _platform.prepareProxy();

  /// 启动劫持。Android 启动本地 VPN + hook 服务器；桌面启动捕获代理 + 系统代理；
  /// iOS 启动本地 hook 服务器。
  static Future<void> startProxy() => _platform.startProxy();

  /// 停止劫持，恢复系统状态。
  static Future<void> stopProxy() => _platform.stopProxy();

  /// 劫持是否正在运行。
  static Future<bool> isProxyRunning() => _platform.isProxyRunning();

  // ---- 授权链接 ----

  /// 获取 hook 短链接（发到微信/浏览器里打开）。[type] 为 "maimai" 或 "chunithm"。
  static Future<String> getHookUrl(String type) => _platform.getHookUrl(type);

  /// 直接获取授权链接（不经过 hook）。[type] 为 "maimai-dx" 或 "chunithm"。
  static Future<String> getAuthUrl(String type) => _platform.getAuthUrl(type);

  /// 用捕获的授权链接换取会话 cookie。
  static Future<Map<String, String>> getCookieByAuthUrl(String authUrl) =>
      _platform.getCookieByAuthUrl(authUrl);

  // ---- 成绩抓取 ----

  /// 抓取中二节奏成绩页面。返回 { 难度名: HTML }。
  ///
  /// [difficulties] 参考 [chuniDifficulties]
  /// （0..8 = basic, advanced, expert, master, ultima, worldsEnd, recent,
  /// home, playerData）。
  static Future<Map<String, String>> fetchChunithmScores(
    String authUrl, {
    List<int>? difficulties,
  }) =>
      _platform.fetchChunithmScores(authUrl, difficulties: difficulties);

  /// 抓取舞萌成绩页面。返回 { 难度名: HTML }。
  ///
  /// [difficulties] 参考 [maimaiDifficulties]
  /// （0..4 = Basic, Advanced, Expert, Master, Re:Master）。
  static Future<Map<String, String>> fetchMaimaiScores(
    String authUrl, {
    List<int>? difficulties,
  }) =>
      _platform.fetchMaimaiScores(authUrl, difficulties: difficulties);

  /// 事件流：
  /// - { type: "status", data: "running"/"stopped", subType: 详情 }
  /// - { type: "log", data: 日志内容 }
  /// - { type: "authUrl", data: 捕获到的授权链接 }
  static Stream<Map<String, dynamic>> get events => _platform.events;
}

/// 供 flutter 生成的 plugin registrant 调用（pubspec 里各平台 dartPluginClass）。
class WahlapProxyRegister {
  static void registerWith() {
    if (defaultTargetPlatform == TargetPlatform.android) {
      WahlapProxyPlatform.instance = ImplementNative();
    } else {
      WahlapProxyPlatform.instance = ImplementLocal();
    }
  }
}
