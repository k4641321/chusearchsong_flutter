import 'dart:async';

import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform;

import 'src/wahlap_proxy_platform.dart';
import 'src/implement_local.dart';
import 'src/implement_native.dart';

export 'src/wahlap_client.dart' show WahlapClient;

/// MaiproberPlus 的代理（劫持）+ 抓取结果获取的 Flutter 插件（全平台，web 除外）。
///
/// 流程：
/// 1. [recoverProxy] 可选：恢复上次异常退出残留的系统代理（内部自动调用）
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

  /// 中二节奏 (chunithm) 抓取页面索引
  ///
  /// 0..13 = basic, advanced, expert, master, ultima, worldsEnd, recent,
  /// home, playerData, collection(角色), nameplate(名牌版), mapIcon(地图头像),
  /// trophy(主称号，仅图片称号可用), playlog(最近游玩记录)
  static const chuniDifficulties = <int>[0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14];

  /// 舞萌 (maimai) 抓取页面索引
  ///
  /// 0..10 = Basic, Advanced, Expert, Master, Re:Master, utage(宴会场),
  /// friendCode(玩家信息), collection(头像), nameplate(姓名框), frame(背景),
  /// record(最近游玩记录)
  static const maimaiDifficulties = <int>[0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10];

  static WahlapProxyPlatform get _platform =>
      WahlapProxyPlatform.instance;

  // ---- 劫持（代理）控制 ----

  /// 恢复上次异常退出（崩溃/强杀进程）残留的系统代理劫持。
  ///
  /// 返回是否执行了恢复。[prepareProxy]/[startProxy] 内部会自动调用，
  /// 通常无需手动调用；应用启动时主动调用可尽早还原。
  static Future<bool> recoverProxy() => _platform.recoverProxy();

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

  /// 捕获代理监听的端口；0 表示没有捕获代理或代理尚未启动。
  ///
  /// iOS 无法在 App 内设置系统代理：调用 [startProxy] 后需要用这个端口
  /// 提示用户手动把 Wi-Fi HTTP 代理设为 `127.0.0.1:<端口>`，授权回跳
  /// 才会被捕获。桌面平台由插件自动设置系统代理，一般无需使用。
  static Future<int> getCapturePort() => _platform.getCapturePort();

  // ---- 授权链接 ----

  /// 获取 hook 短链接（发到微信/浏览器里打开）。[type] 为 "maimai" 或 "chunithm"。
  static Future<String> getHookUrl(String type) => _platform.getHookUrl(type);

  /// 直接获取授权链接（不经过 hook）。[type] 为 "maimai-dx" 或 "chunithm"。
  static Future<String> getAuthUrl(String type) => _platform.getAuthUrl(type);

  /// 用捕获的授权链接换取会话 cookie。
  static Future<Map<String, String>> getCookieByAuthUrl(String authUrl) =>
      _platform.getCookieByAuthUrl(authUrl);

  // ---- 成绩抓取 ----

  /// 抓取中二节奏页面。返回 { 页面名: HTML }。
  ///
  /// [difficulties] 参考 [chuniDifficulties]
  /// （0..13 = basic, advanced, expert, master, ultima, worldsEnd, recent,
  /// home, playerData, collection, nameplate, mapIcon, trophy, playlog）。
  /// 默认抓取 0..8（成绩相关页面），收藏品等页面按需追加。
  static Future<Map<String, String>> fetchChunithmScores(
    String authUrl, {
    List<int>? difficulties,
  }) =>
      _platform.fetchChunithmScores(authUrl, difficulties: difficulties);

  /// 抓取舞萌页面。返回 { 页面名: HTML }。
  ///
  /// [difficulties] 参考 [maimaiDifficulties]
  /// （0..10 = Basic, Advanced, Expert, Master, Re:Master, utage, friendCode,
  /// collection, nameplate, frame, record）。
  /// 默认抓取 0..6（成绩 + 宴会场 + 玩家信息），收藏品等页面按需追加。
  static Future<Map<String, String>> fetchMaimaiScores(
    String authUrl, {
    List<int>? difficulties,
  }) =>
      _platform.fetchMaimaiScores(authUrl, difficulties: difficulties);

  /// 逐曲抓取中二节奏单曲详情页（含每曲游玩次数 / PC 数）。
  ///
  /// `record/musicDetail/` 是通用页面，需先 POST `sendMusicDetail/` 指定曲目：
  /// 传 `idx`（乐曲 id）+ `genre` + `diff`（难度），三元组来自成绩列表页
  /// （basic..ultima HTML 里每曲条目的 hidden input）。
  /// 返回 { '$idx-$diff': musicDetail HTML }。每曲两次请求，只传需要的曲目。
  static Future<Map<String, String>> fetchChunithmMusicDetails(
    String authUrl,
    List<({int idx, int genre, int diff})> songs,
  ) =>
      _platform.fetchChunithmMusicDetails(authUrl, songs);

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
