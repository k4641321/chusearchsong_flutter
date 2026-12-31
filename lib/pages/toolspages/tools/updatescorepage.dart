import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'package:chusearchsong_flutter/function/request.dart';
import 'package:flutter/services.dart';
import 'package:wahlap_proxy/wahlap_proxy.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../function/toolsfun/updatescorepagefun.dart';

class Updatescorepage extends StatefulWidget {
  const Updatescorepage({super.key});

  @override
  State<Updatescorepage> createState() => _UpdatescorepageState();
}

class _UpdatescorepageState extends State<Updatescorepage> {
  bool onProxy = false;
  String authUrl = '';
  Map<String, dynamic> scores = {};
  StreamSubscription? _sub;
  bool _isFetching = false;
  bool _isUploading = false;
  String _statusMessage = '等待开始';

  /// 捕获代理端口（iOS 需提示用户手动填写到 Wi-Fi 代理里）。
  int? _capturePort;

  /// iOS 不允许应用内设置系统代理，需要引导用户手动配置。
  bool get _isIos => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  Future<void> _refreshCapturePort() async {
    final port = await WahlapProxy.getCapturePort();
    if (!mounted) return;
    setState(() => _capturePort = port > 0 ? port : null);
  }

  Future<void> init() async {
    // wahlapClient = WahlapClient();
  }

  @override
  void initState() {
    super.initState();
    _sub = WahlapProxy.events.listen((event) {
      switch (event['type']) {
        case 'authUrl': // 捕获到带 token 的授权链接
          final data = event['data'];
          if (data is String && data.isNotEmpty) {
            final bool isNewAuthUrl = data != authUrl;
            if (mounted) {
              setState(() {
                authUrl = data;
                _statusMessage = '授权已完成，正在抓取成绩';
              });
              // 授权成功后自动开始抓取成绩（同一授权链接不重复触发）。
              if (isNewAuthUrl) unawaited(_fetchScores());
            } else {
              authUrl = data;
            }
            // 授权链接含 token：只记录长度，避免敏感信息写入日志。
            log('authUrl captured, length=${authUrl.length}');
          }
          break;
        case 'status': // running / stopped
          if (mounted && event['data'] == 'running') {
            unawaited(_refreshCapturePort());
          } else if (mounted) {
            setState(() => _capturePort = null);
          }
          break;
        case 'log': // 运行日志
          break;
      }
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    WahlapProxy.stopProxy();
    super.dispose();
  }

  Future<void> _fetchScores() async {
    if (_isFetching) return;
    if (authUrl.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('请先完成授权')));
      return;
    }
    setState(() {
      _isFetching = true;
      _statusMessage = '正在抓取成绩';
    });
    try {
      final fetchedScores = await WahlapProxy.fetchChunithmScores(authUrl);
      if (!mounted) return;
      setState(() {
        scores = fetchedScores;
        _statusMessage = '成绩已抓取，共 ${scores.length} 条';
      });
      log('成绩数据已更新');
    } catch (e, s) {
      log('抓取成绩失败: $e\n$s');
      if (!mounted) return;
      setState(() => _statusMessage = '成绩抓取失败');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('抓取失败，请稍后重试')));
    } finally {
      if (mounted) {
        setState(() => _isFetching = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) {
      final cs = Theme.of(context).colorScheme;
      return Scaffold(
        appBar: AppBar(
          title: const Text('更新成绩Beta'),
          centerTitle: false,
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          scrolledUnderElevation: 0,
        ),
        body: SafeArea(
          top: false,
          child: LayoutBuilder(
            builder: (context, constraints) {
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildStatusCard(cs),
                        const SizedBox(height: 12),
                        _buildStepCard(
                          cs: cs,
                          number: '01',
                          title: '开启代理',
                          icon: Icons.router_rounded,
                          child: _buildSwitchItem(
                            icon: Icons.shield_outlined,
                            title: onProxy ? '代理正在运行' : '启动代理',
                            subtitle: onProxy ? '本地代理已启用' : '启用后可进入授权流程',
                            value: onProxy,
                            onChanged: (value) async {
                              setState(() {
                                onProxy = value;
                                _statusMessage = value ? '代理已启动' : '代理已停止';
                              });
                              if (value) {
                                final granted =
                                    await WahlapProxy.prepareProxy();
                                if (granted) {
                                  await WahlapProxy.startProxy();
                                  await _refreshCapturePort();
                                } else {
                                  if (mounted) {
                                    setState(() {
                                      onProxy = false;
                                      _statusMessage = '需要代理权限';
                                    });
                                  }
                                }
                              } else {
                                await WahlapProxy.stopProxy();
                                if (mounted) {
                                  setState(() => _capturePort = null);
                                }
                              }
                            },
                            isFirst: true,
                            isLast: true,
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (_isIos) ...[
                          _buildIosProxyGuide(cs),
                          const SizedBox(height: 12),
                        ],
                        _buildStepCard(
                          cs: cs,
                          number: '02',
                          title: '获取授权',
                          icon: Icons.link_rounded,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                '复制授权链接并发送到任意聊天窗口，点击后完成微信授权。',
                                style: TextStyle(
                                  color: cs.onSurfaceVariant,
                                  height: 1.45,
                                ),
                              ),
                              const SizedBox(height: 12),
                              FilledButton.icon(
                                onPressed: () async {
                                  try {
                                    final hookUrl =
                                        await WahlapProxy.getHookUrl(
                                          'chunithm',
                                        );
                                    await Clipboard.setData(
                                      ClipboardData(text: hookUrl),
                                    );
                                    if (!context.mounted) return;
                                    setState(() => _statusMessage = '授权链接已复制');
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('复制成功，请前往微信访问'),
                                      ),
                                    );
                                  } catch (e, s) {
                                    log('复制 hook 地址失败: $e\n$s');
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('复制失败，请稍后重试'),
                                      ),
                                    );
                                  }
                                },
                                icon: const Icon(Icons.copy_rounded, size: 18),
                                label: const Text('复制授权链接'),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        _buildStepCard(
                          cs: cs,
                          number: '03',
                          title: '抓取成绩',
                          icon: Icons.download_rounded,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                authUrl.isEmpty
                                    ? '请先完成第二步微信授权'
                                    : '授权已就绪，可以抓取最新成绩',
                                style: TextStyle(color: cs.onSurfaceVariant),
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed: _isFetching ? null : _fetchScores,
                                icon: _isFetching
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(Icons.sync_rounded, size: 18),
                                label: Text(_isFetching ? '正在抓取...' : '抓取成绩'),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        _buildStepCard(
                          cs: cs,
                          number: '04',
                          title: '上传落雪',
                          icon: Icons.cloud_upload_rounded,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                scores.isEmpty ? '等待成绩抓取完成' : '成绩已准备，可以上传',
                                style: TextStyle(color: cs.onSurfaceVariant),
                              ),
                              const SizedBox(height: 12),
                              FilledButton.icon(
                                onPressed: _isUploading
                                    ? null
                                    : () async {
                                        if (scores.isEmpty) {
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            const SnackBar(
                                              content: Text('请先抓取成绩'),
                                            ),
                                          );
                                          return;
                                        }
                                        setState(() {
                                          _isUploading = true;
                                          _statusMessage = '正在上传成绩';
                                        });
                                        try {
                                          final updateScores = parseScore(
                                            scores: scores,
                                          );
                                          if (updateScores.isEmpty) {
                                            if (!context.mounted) return;
                                            setState(
                                              () => _statusMessage = '没有可上传的成绩',
                                            );
                                            return;
                                          }
                                          final rawResult =
                                              await postScoreToLxns(
                                                updateScores,
                                              );
                                          final dynamic decoded;
                                          try {
                                            decoded = jsonDecode(rawResult);
                                          } catch (_) {
                                            log('落雪返回非 JSON 内容: $rawResult');
                                            rethrow;
                                          }
                                          final updateScoresResult =
                                              decoded as Map<String, dynamic>;
                                          if (updateScoresResult['code'] !=
                                                  null &&
                                              updateScoresResult['code'] !=
                                                  200) {
                                            final message =
                                                updateScoresResult['message'];
                                            if (!context.mounted) return;
                                            setState(
                                              () => _statusMessage = '上传失败',
                                            );
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  '错误：状态码${updateScoresResult['code']}${message == null ? '' : '\nmessage:$message'}',
                                                ),
                                              ),
                                            );
                                          } else {
                                            if (!context.mounted) return;
                                            setState(
                                              () => _statusMessage = '成绩上传完成',
                                            );
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  '上传成功，更新成绩 ${updateScoresResult['data'].length} 条',
                                                ),
                                              ),
                                            );
                                          }
                                        } catch (e, s) {
                                          log('解析成绩失败: $e\n$s');
                                          if (!context.mounted) return;
                                          setState(
                                            () => _statusMessage = '上传失败',
                                          );
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            const SnackBar(
                                              content: Text('上传失败，请稍后重试'),
                                            ),
                                          );
                                        } finally {
                                          if (mounted) {
                                            setState(
                                              () => _isUploading = false,
                                            );
                                          }
                                        }
                                      },
                                icon: _isUploading
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.cloud_done_rounded,
                                        size: 18,
                                      ),
                                label: Text(_isUploading ? '正在上传...' : '上传到落雪'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );
    } else {
      return Scaffold(
        appBar: AppBar(
          title: const Text('更新成绩'),
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          scrolledUnderElevation: 0,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.devices_other_rounded,
                        size: 48,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        '当前平台暂不支持',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '成绩更新目前仅支持 Android 和 Windows 平台。',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }
  }

  Widget _buildStatusCard(ColorScheme cs) {
    final bool ready = authUrl.isNotEmpty;
    final bool complete = scores.isNotEmpty;
    final IconData statusIcon = complete
        ? Icons.check_circle_rounded
        : ready
        ? Icons.verified_rounded
        : Icons.info_outline_rounded;
    final Color statusColor = complete
        ? cs.tertiary
        : ready
        ? cs.primary
        : cs.onSurfaceVariant;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            cs.primaryContainer.withAlpha(190),
            cs.secondaryContainer.withAlpha(150),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cs.primary.withAlpha(35)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: cs.surface.withAlpha(220),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(statusIcon, color: statusColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '更新状态',
                  style: TextStyle(
                    fontSize: 12,
                    color: cs.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _statusMessage,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          if (scores.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: cs.surface.withAlpha(220),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '${scores.length}',
                style: TextStyle(
                  color: cs.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStepCard({
    required ColorScheme cs,
    required String number,
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cs.outlineVariant.withAlpha(120)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: cs.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, size: 20, color: cs.onPrimaryContainer),
                ),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                Text(
                  number,
                  style: TextStyle(
                    color: cs.primary.withAlpha(150),
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }

  /// iOS 专属：应用内无法设置系统代理，只能引导用户手动把 Wi-Fi 代理指向
  /// 本机捕获代理端口。
  Widget _buildIosProxyGuide(ColorScheme cs) {
    final port = _capturePort;
    final String endpoint = port == null ? '127.0.0.1:<端口>' : '127.0.0.1:$port';
    return _buildStepCard(
      cs: cs,
      number: 'iOS',
      title: '手动配置代理',
      icon: Icons.settings_ethernet_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'iOS 不允许应用自动修改系统代理，请手动设置一次：',
            style: TextStyle(color: cs.onSurfaceVariant, height: 1.45),
          ),
          const SizedBox(height: 10),
          _buildIosGuideLine(cs, '1', '打开「设置 → 无线局域网」，点击当前 Wi-Fi 右侧的 ⓘ'),
          _buildIosGuideLine(cs, '2', '下滑到底部「配置代理」，选择「手动」'),
          _buildIosGuideLine(cs, '3', '服务器填 127.0.0.1，端口填下方显示的端口'),
          _buildIosGuideLine(cs, '4', '完成授权后回到这里关闭代理，避免其它 App 无法联网'),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: cs.primaryContainer.withAlpha(120),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: cs.primary.withAlpha(40)),
            ),
            child: Row(
              children: [
                Icon(Icons.lan_rounded, size: 20, color: cs.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '服务器 / 端口',
                        style: TextStyle(
                          fontSize: 12,
                          color: cs.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      SelectableText(
                        endpoint,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'monospace',
                          color: port == null
                              ? cs.onSurfaceVariant
                              : cs.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: '复制端口',
                  onPressed: port == null
                      ? null
                      : () async {
                          await Clipboard.setData(ClipboardData(text: '$port'));
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('端口已复制')),
                          );
                        },
                  icon: const Icon(Icons.copy_rounded, size: 20),
                ),
              ],
            ),
          ),
          if (port == null) ...[
            const SizedBox(height: 8),
            Text(
              '请先开启第 01 步代理，端口在代理启动后才可用。',
              style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildIosGuideLine(ColorScheme cs, String index, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 20,
            height: 20,
            margin: const EdgeInsets.only(top: 2, right: 8),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: cs.primaryContainer,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              index,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: cs.onPrimaryContainer,
              ),
            ),
          ),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13,
                height: 1.45,
                color: cs.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSwitchItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    required bool isFirst,
    required bool isLast,
  }) {
    final borderRadius = BorderRadius.vertical(
      top: isFirst ? const Radius.circular(15) : Radius.zero,
      bottom: isLast ? const Radius.circular(15) : Radius.zero,
    );

    return Material(
      color: Theme.of(context).colorScheme.primaryContainer.withAlpha(120),
      borderRadius: borderRadius,
      child: Padding(
        padding: const EdgeInsets.only(left: 16, right: 8),
        child: SwitchListTile(
          contentPadding: EdgeInsets.zero,
          secondary: Icon(icon, size: 28),
          title: Text(title, style: const TextStyle(fontSize: 16)),
          subtitle: Text(
            subtitle,
            style: TextStyle(
              fontSize: 13,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          value: value,
          onChanged: onChanged,
        ),
      ),
    );
  }
}
