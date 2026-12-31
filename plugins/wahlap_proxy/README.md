# wahlap_proxy

A Flutter plugin that ports the core proxy & capture functionality of
[MaiproberPlus](https://github.com/SkyDynamic/MaiproberPlus) (舞萌/中二节奏成绩获取工具).

它通过劫持微信公众号的 OAuth 授权回跳链接，捕获会话凭证，
然后用该凭证抓取成绩页面 HTML。

## 平台支持

| Android | iOS | Windows | macOS | Linux |
|:---:|:---:|:---:|:---:|:---:|
| ✅ VPN 劫持 | ✅ 本地 hook + 手动代理 | ✅ 系统代理劫持 | ✅ 系统代理劫持 | ✅ 系统代理劫持 |

各平台捕获原理（同一目标：截获 `tgk-wcaime.wahlap.com` 的明文 OAuth 回跳）：

- **Android**：本地 VPN（VpnService）劫持全部流量，`wahlap.com:80` 明文请求
  被导入捕获隧道解析 URL（完整移植 MaiproberPlus 的 Java VPN 栈）
- **Windows/Linux/macOS**：启动本地捕获代理 + 把系统 HTTP 代理指向它；
  授权链接的 `redirect_uri` 已降级为 http，token 回跳是明文请求，经代理时被捕获
- **iOS**：本地 hook 服务器（iOS 不允许 App 内设置系统代理，用户手动配置 Wi-Fi
  HTTP 代理指向 127.0.0.1 后同样可捕获）

## iOS 配置（宿主 App 的 Info.plist）

插件在 iOS 上是纯 Dart 实现（`dartPluginClass: WahlapProxyRegister`），
没有原生代码、不需要改 Podfile，也**不要**手改 `GeneratedPluginRegistrant.m`
（由 `.dart_tool/flutter_build/dart_plugin_registrant.dart` 自动生成）。

但 hook 服务器与捕获代理都跑在本机回环地址上，且 OAuth 回跳被降级成明文 http，
所以宿主 App 的 `ios/Runner/Info.plist` 必须放宽 ATS：

```xml
<key>NSAppTransportSecurity</key>
<dict>
    <!-- 放行 unqualified domain / .local / IP 直连（127.0.0.1 属 IP 直连） -->
    <key>NSAllowsLocalNetworking</key>
    <true/>
    <key>NSExceptionDomains</key>
    <dict>
        <!-- iOS 17+ 默认禁止直连 IP，需显式列出回环地址 -->
        <key>127.0.0.1</key>
        <dict>
            <key>NSExceptionAllowsInsecureHTTPLoads</key>
            <true/>
        </dict>
    </dict>
</dict>
<!-- 可选：回环地址本身不触发本地网络权限，但若以后要访问局域网/组播则必须有 -->
<key>NSLocalNetworkUsageDescription</key>
<string>用于在本机启动授权 hook 服务并捕获华立（wahlap）登录回调</string>
```

说明：

- 只用了最小放宽，**没有**开启 `NSAllowsArbitraryLoads`；
- 插件 socket 只 `bind` 到 `InternetAddress.loopbackIPv4`（`hook_server.dart`、
  `capture_proxy.dart`），不监听局域网，因此**不需要** `NSBonjourServices`；
  访问 `127.0.0.1` 也不会弹本地网络权限框，`NSLocalNetworkUsageDescription`
  属于预防性配置；
- `NSExceptionAllowsInsecureHTTPLoads` 的域名条目不能带端口、不支持通配符；
- 若业务代码还有其它明文 http 域名（如 `sega-register.wahlap.net`、
  高德瓦片 `wprd04.is.autonavi.com`），另需各自加一条 `NSExceptionDomains` 条目。

iOS 使用前提：应用内无法设置系统代理，必须提示用户进入
**设置 → 无线局域网 → 当前网络 → 配置代理 → 手动**，服务器填 `127.0.0.1`，
端口填捕获代理端口。端口由 [`WahlapProxy.getCapturePort()`] 提供（代理未启动时为 0），
用完记得手动关掉代理。

```dart
await WahlapProxy.startProxy();
final port = await WahlapProxy.getCapturePort(); // 例如 52341
// 引导用户把 Wi-Fi HTTP 代理设为 127.0.0.1:port
```

## macOS 配置（entitlements）

macOS 走「捕获代理 + 系统代理劫持」，App 既是 socket 服务端（监听回环端口、
执行 `networksetup`）又是客户端（代理转发、抓取成绩页），因此
`macos/Runner/DebugProfile.entitlements` 与 `macos/Runner/Release.entitlements`
都必须开启：

```xml
<key>com.apple.security.network.client</key>
<true/>
<key>com.apple.security.network.server</key>
<true/>
```

沙箱下缺 `network.client` 会让所有出站连接（含代理转发与成绩抓取）直接失败。

## 功能

- **代理劫持**（全平台，见上表）
- **授权链接捕获**：自动捕获带 token 的 OAuth 回跳 URL
- **成绩抓取**：用捕获的授权 URL 获取会话 cookie，抓取中二节奏（7 个难度 + 主页 + 玩家信息）与
  舞萌 DX（5 个难度）的成绩页面 HTML
- **内置 hook 服务器**：8284 端口提供 `/0`（maimai）/ `/1`（chunithm）短链跳转

## 使用

```dart
import 'package:wahlap_proxy/wahlap_proxy.dart';

// 监听事件（授权捕获 / 状态 / 日志）
WahlapProxy.events.listen((event) {
  switch (event['type']) {
    case 'authUrl':
      final authUrl = event['data'] as String; // 捕获到授权链接
      break;
    case 'status':
      break; // running / stopped
  }
});

// 1. 请求权限（Android 首次弹 VPN 授权对话框；其他平台恒 true）
final granted = await WahlapProxy.prepareProxy();

// 2. 启动劫持（Android: VPN / 桌面: 系统代理 / iOS: hook 服务器）
await WahlapProxy.startProxy();

// iOS 需手动配置 Wi-Fi 代理，端口从这里取（代理未启动时为 0）
final port = await WahlapProxy.getCapturePort();

// 3. 把 hook 链接发给用户，在微信/浏览器中打开
final hookUrl = await WahlapProxy.getHookUrl('chunithm');

// 4. 用户完成 OAuth 后，事件流推送 authUrl

// 5. 用捕获的 authUrl 抓成绩
final scores = await WahlapProxy.fetchChunithmScores(authUrl);
// scores: {'basic': '<html>...', 'advanced': '<html>...', ...}

// 6. 停止并恢复系统状态
await WahlapProxy.stopProxy();
```

### 难度 / 页面索引

| 游戏 | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | 11 | 12 | 13 | 14 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| chunithm | basic | advanced | expert | master | ultima | worldsEnd | recent | home | playerData | collection | nameplate | mapIcon | trophy | playlog | courseList |
| maimai | Basic | Advanced | Expert | Master | Re:Master | utage | friendCode | collection | nameplate | frame | record | — | — | — |

chunithm 各页面对应的源页面：

- 玩家信息：`home/playerData`
- 角色收藏：`collection` ；名牌版：`collection/nameplate` ；地图头像：`collection/mapIcon`
- 主称号（仅图片称号可用）：`collection/trophy/setMain`
- 最近游玩记录：`record/playlog`；段位认定：`record/courseList/`
- 最佳成绩 BASIC ~ ULTIMA：`record/musicGenre` ；WORLD'S END：`record/worldsEndList`
- 主页：`home/`；Rating 最近：`home/playerData/ratingDetailRecent/`

maimai 各页面对应的源页面（`https://maimai.wahlap.com/maimai-mobile/` 下）：

- 玩家信息：`friend/userFriendCode/`
- 头像：`collection/` ；姓名框：`collection/nameplate/` ；背景：`collection/frame/`
- 最近游玩记录：`record/`
- 最佳成绩 BASIC ~ Re:MASTER：`record/musicSort/search/?search=V&sort=1&playCheck=on&diff={难度名}`
  （筛选条件保持不变，否则可能导致曲目解析不准确）
- 宴会场：`record/musicGenre/search/?genre=99&diff=10`

chunithm 默认抓取 0..8（成绩相关页面）；maimai 默认抓取 0..6（成绩 + 宴会场 + 玩家信息）。收藏品类页面按需传入 `difficulties`。

常用组合：

- 玩家信息：索引 `8`（`home/playerData`，含玩家名 / Rating / 好友码 / 总游玩次数等）
- 段位认定：索引 `14`（`record/courseList/`）
- 乐曲 PC 数（可选）：索引 `13`（`record/playlog`，按游玩记录聚合每曲游玩次数）


### 乐曲 PC 数（游玩次数）

`record/musicDetail/` 是单曲详情页（含游玩次数），但它是通用链接，不能直接指定曲目：
需要先 `POST record/musicGenre/sendMusicDetail/` 提交 `idx`（乐曲 id）+ `genre` + `diff`（难度）+ `token`，
再 `GET record/musicDetail/` 渲染该曲详情（POST-Redirect-GET 模式）。

曲目三元组来自成绩列表页（basic..ultima）HTML 中每曲条目的 hidden input：

```html
<form action=".../record/musicGenre/sendMusicDetail/" method="post">
  <div class="w388 musiclist_box bg_basic">
    <div class="music_title">曲名</div>
    <input type="hidden" name="idx" value="2864" />
    <input type="hidden" name="genre" value="99"/>
    <input type="hidden" name="diff" value="0" />
    <input type="hidden" name="token" value="..." />
  </div>
</form>
```

详情页一次返回该曲**所有已游玩难度**的数据 —— 每个已游玩难度一个 `.music_box` 块（如 `bg_advanced` / `bg_expert` / `bg_master`），内含该难度的分数、游玩次数、达成图标；未游玩的难度不出现。因此同一曲目只需抓取一次，多个难度共享同一份 HTML。

游玩次数的 DOM 结构（在难度块内）：`游玩次数：` 标题旁的 `<div class="musicdata_score_num"><span class="text_b">1次</span></div>`。

插件封装为 `fetchChunithmMusicDetails`：

```dart
// 从已抓取的 basic..ultima 页面解析出曲目三元组后：
final details = await WahlapProxy.fetchChunithmMusicDetails(authUrl, [
  (idx: 2864, genre: 99, diff: 0),
  (idx: 8001, genre: 99, diff: 4),
]);
// details: {'2864-0': '<html>...', '8001-4': '<html>...'}
// musicDetail HTML 内含该曲的游玩次数（PC 数）等明细
```

同一 `idx` 只抓取一次（详情页含所有已游玩难度），传入的每个 `(idx, diff)` 三元组都会得到对应键的 HTML。每曲两次请求（POST + GET），曲目多时耗时较长，只传需要的曲目（如仅已有成绩的）。

### 错误处理

- **授权链接与游戏不匹配**：`fetchChunithmScores` / `fetchMaimaiScores` 会先校验 authUrl 的回调类型（`/wc_auth/oauth/callback/chunithm` vs `maimai-dx`），拿舞萌的授权链接抓中二（或反过来）会立即抛出带说明的 `IOException`，而不是抓回一堆错误页。
- **wahlap 错误页**：任意页面返回「错误码: 200002 连接时间已过期」之类的错误页时，抓取立即失败并抛出包含错误码的异常。正常成绩/收藏页面不含该标记，不会误报。
- 出现这两类错误说明会话已失效（授权过期、或用错游戏的链接），重新 `getHookUrl` 并在微信里完成授权即可。

## 「查分进程已开始」卡住问题

hook 链接打开一次后如果再次打开一直显示「查分进程已开始，请耐心等待」，是 hooking 状态未解锁。现在的解锁时机：

- 授权链接被捕获（拿到 authUrl 事件）时立即解锁，可马上发起下一次授权；
- `fetchChunithmScores` / `fetchMaimaiScores` 结束（无论成败）后解锁；
- 置位超过 10 分钟自动超时解锁（用户放弃登录的场景）；
- `stopProxy` 停止时解锁。

## 异常退出与系统代理还原

桌面（Windows/Linux/macOS）劫持系统代理时：

- 启动前会完整备份用户原有代理设置（Windows 备份 `ProxyEnable` + `ProxyServer` 两项），停止时原样还原；
- 若原有代理是启用的本地 `127.0.0.1:端口` 但该端口已无人监听（上次崩溃残留的死配置），按无代理处理，不还原死端口；
- 进程被强杀（任务管理器结束进程等）来不及还原时，备份文件保留在临时目录，下次应用启动（或 `prepareProxy`/`startProxy`）会检测并自动还原；也可手动调用 `WahlapProxy.recoverProxy()`；
- 只有本次确实劫持过系统代理，停止时才会还原，不会误动用户自己的代理软件设置。

## 原理

授权 URL 获取方式（全平台一致）：GET
`https://tgk-wcaime.wahlap.com/wc_auth/oauth/authorize/{type}`
跟随重定向取最终 URL，并把 `redirect_uri=https` 降级为 `http`，
使 token 回跳走明文 HTTP 80 端口从而可被捕获。

### Android VPN 栈（Java 移植）

- `LocalVpnService` 建立 TUN 接口（26.26.26.2/32），路由表覆盖公网（绕过私网段）
- DNS 查询被劫持：A 记录解析到假 IP（26.25.0.0/16 网段），建立 NAT 会话
- TCP 流量经 NAT 重写后送入本地 `TcpProxyServer`
- 目标为 `wahlap.com:80` 的明文 HTTP 流量被导入 `HttpCapturerTunnel`，
  其解析请求行 + Host 头还原完整 URL；命中 `tgk-wcaime.wahlap.com` 时触发授权捕获
- 其余流量经 `RawTunnel` 直连转发（socket 被 `protect()` 排除出 VPN 路由）

### 桌面捕获代理（纯 Dart）

- 原始 `ServerSocket` 实现的 HTTP 代理（支持 CONNECT 隧道盲转发）
- 系统代理设置：Windows 走注册表 + `InternetSetOption` 广播；macOS 走 `networksetup`；
  Linux 走 `gsettings`
- 停止时自动恢复原系统代理设置

