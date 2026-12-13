// 监听事件（放在 initState 里）
ChunithmProxy.events.listen((event) {
  switch (event['type']) {
    case 'authUrl':   // 捕获到带 token 的授权链接
      final authUrl = event['data'] as String;
      break;
    case 'status':    // running / stopped
      break;
    case 'log':       // 运行日志
      break;
  }
});

// 1. 请求权限（Android 首次弹 VPN 授权；其他平台恒 true）
final granted = await ChunithmProxy.prepareProxy();

// 2. 启动劫持（Android: VPN / Win/Linux/macOS: 系统代理 / iOS: hook 服务器）
await ChunithmProxy.startProxy();

// 3. 把 hook 链接给用户在微信里打开
final hookUrl = await ChunithmProxy.getHookUrl('chunithm');

// 4. 用户完成 OAuth 后，事件流自动推送 authUrl

// 5. 抓成绩（中二现在含 home/playerData 共 9 项）
final scores = await ChunithmProxy.fetchChunithmScores(authUrl);
// scores: {'basic': '...', ..., 'recent': '...', 'home': '...', 'playerData': '...'}

// 舞萌
final maimaiScores = await ChunithmProxy.fetchMaimaiScores(authUrl);

// 6. 停止并恢复系统状态（系统代理会自动还原）
await ChunithmProxy.stopProxy();