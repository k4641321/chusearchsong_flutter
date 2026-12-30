import 'dart:convert';

import 'package:chusearchsong_flutter/function/request.dart';
import 'package:chusearchsong_flutter/function/writeandreadfun.dart';
import 'package:flutter/material.dart';
import '../../../function/infopagefun/settingspagefun.dart';

class LxnsSettingsPage extends StatefulWidget {
  const LxnsSettingsPage({super.key});

  @override
  State<LxnsSettingsPage> createState() => _LxnsSettingsPageState();
}

class _LxnsSettingsPageState extends State<LxnsSettingsPage> {
  final TextEditingController tokenController = TextEditingController();

  final ScrollController _scrollController = ScrollController();
  final TextEditingController _textEditingController = TextEditingController();

  bool _obscureToken = true;
  bool _saving = false;
  bool _fetchingToken = false;

  Future<void> loadtextfield() async {
    Map<String, dynamic> result = await loadlxnsconfig(context);
    if (result.isEmpty) return;
    if (!mounted) return;
    setState(() {
      tokenController.text = result['token'] ?? '';
    });
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  Future<void> _saveToken() async {
    if (_saving) return;
    final String token = tokenController.text.trim();
    if (token.isEmpty) {
      _showSnack('请先填写 Token');
      return;
    }

    setState(() => _saving = true);
    final ValueNotifier<String> progress = ValueNotifier('正在保存 Token…');
    bool dialogOpen = true;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => PopScope(
        canPop: false,
        child: AlertDialog(
          content: Row(
            children: [
              const SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(strokeWidth: 3),
              ),
              const SizedBox(width: 20),
              Flexible(
                child: ValueListenableBuilder<String>(
                  valueListenable: progress,
                  builder: (context, value, _) => Text(value),
                ),
              ),
            ],
          ),
        ),
      ),
    ).whenComplete(() => dialogOpen = false).whenComplete(progress.dispose);

    String? errorMessage;
    try {
      await savelxnstokenconfig(lxnstoken: token, context: context);
      progress.value = '正在获取玩家数据…';
      final WriteData writeData = await WriteData.create();
      await Future.wait([
        writeData.writePlayerAllScoreData(),
        writeData.writePlayerB50Data(),
        writeData.writePlayerRatingTrendData(),
        writeData.writePlayerInfoData(),
      ]);
      if (!mounted) return;
      await SongDataStore.instance.loadAll(context);
    } catch (e) {
      errorMessage = '保存失败：$e';
    } finally {
      if (dialogOpen && mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
      if (mounted) setState(() => _saving = false);
    }

    if (!mounted) return;
    _showSnack(errorMessage ?? '保存成功');
  }

  Future<void> _fetchTokenByCode() async {
    if (_fetchingToken) return;
    final String code = _textEditingController.text.trim();
    if (code.isEmpty) {
      _showSnack('请先填写授权码');
      return;
    }

    setState(() => _fetchingToken = true);
    try {
      final Map<String, dynamic> result = jsonDecode(
        await requestOAuthCallbackToken(
          SongDataStore.instance.backendUrl,
          code,
        ),
      );
      final dynamic token = result['data']?['token'];
      if (token is! String || token.isEmpty) {
        throw Exception('未获取到 Token');
      }
      if (!mounted) return;
      setState(() {
        tokenController.text = token;
        _textEditingController.clear();
      });
      _showSnack('Token 已自动填充，请点击「保存设置」生效');
    } catch (e) {
      if (!mounted) return;
      _showSnack('请检查授权码是否输错\n错误: $e');
    } finally {
      if (mounted) setState(() => _fetchingToken = false);
    }
  }

  @override
  void initState() {
    super.initState();
    loadtextfield();
  }

  @override
  void dispose() {
    tokenController.dispose();
    _textEditingController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('落雪设置')),
      body: Scrollbar(
        controller: _scrollController,
        child: SingleChildScrollView(
          controller: _scrollController,
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeader(context, colorScheme, textTheme),
                  const SizedBox(height: 24),
                  _buildCard(
                    context,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildSectionTitle(
                          context,
                          title: '个人 API 密钥',
                          icon: Icons.vpn_key_rounded,
                        ),
                        const SizedBox(height: 18),
                        TextField(
                          controller: tokenController,
                          obscureText: _obscureToken,
                          enableSuggestions: false,
                          autocorrect: false,
                          decoration: InputDecoration(
                            labelText: 'Token',
                            hintText: '粘贴落雪 Token',
                            prefixIcon: const Icon(Icons.password_rounded),
                            border: const OutlineInputBorder(),
                            suffixIcon: IconButton(
                              tooltip: _obscureToken ? '显示 Token' : '隐藏 Token',
                              onPressed: () => setState(
                                () => _obscureToken = !_obscureToken,
                              ),
                              icon: Icon(
                                _obscureToken
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          height: 52,
                          child: FilledButton.icon(
                            onPressed: _saving ? null : _saveToken,
                            icon: _saving
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.4,
                                    ),
                                  )
                                : const Icon(Icons.save_outlined),
                            label: Text(_saving ? '正在保存…' : '保存设置'),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '保存后将同步拉取玩家成绩、B50、Rating 趋势与玩家信息。',
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildCard(
                    context,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildSectionTitle(
                          context,
                          title: '方式一 · 手动复制',
                          icon: Icons.open_in_new_rounded,
                        ),
                        const SizedBox(height: 12),
                        _buildInfoRow(
                          context,
                          icon: Icons.touch_app_outlined,
                          title: '前往落雪个人界面',
                          description: '在「第三方」页中复制 Token，然后粘贴到上方输入框。',
                        ),
                        const SizedBox(height: 18),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: FilledButton.tonalIcon(
                            onPressed: openlxnsprofile,
                            icon: const Icon(Icons.link_rounded),
                            label: const Text('打开落雪个人界面'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildCard(
                    context,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildSectionTitle(
                          context,
                          title: '方式二 · 授权自动填充',
                          icon: Icons.verified_user_outlined,
                        ),
                        const SizedBox(height: 12),
                        _buildInfoRow(
                          context,
                          icon: Icons.info_outline_rounded,
                          title: '先授权，再填写授权码',
                          description:
                              '授权完成后会得到一个授权码，填入下方输入框即可自动获取 Token，'
                              '填充后请记得点击「保存设置」。',
                        ),
                        const SizedBox(height: 18),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: OutlinedButton.icon(
                            onPressed: openlxnsAuthorization,
                            icon: const Icon(Icons.key_rounded),
                            label: const Text('前往授权'),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _textEditingController,
                                textInputAction: TextInputAction.done,
                                onSubmitted: (_) => _fetchTokenByCode(),
                                decoration: const InputDecoration(
                                  labelText: '授权码',
                                  hintText: '粘贴授权码',
                                  prefixIcon: Icon(Icons.pin_outlined),
                                  border: OutlineInputBorder(),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            SizedBox(
                              height: 56,
                              child: FilledButton(
                                onPressed: _fetchingToken
                                    ? null
                                    : _fetchTokenByCode,
                                child: _fetchingToken
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.4,
                                        ),
                                      )
                                    : const Text('确定'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    ColorScheme colorScheme,
    TextTheme textTheme,
  ) {
    return Row(
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(
            Icons.cloud_sync_rounded,
            color: colorScheme.onPrimaryContainer,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '连接落雪查分器',
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '配置 Token 后可同步你的成绩数据',
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(
    BuildContext context, {
    required String title,
    required IconData icon,
  }) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return Row(
      children: [
        Icon(icon, size: 20, color: colorScheme.primary),
        const SizedBox(width: 10),
        Text(
          title,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  Widget _buildCard(BuildContext context, {required Widget child}) {
    return Card(
      margin: EdgeInsets.zero,
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(padding: const EdgeInsets.all(20), child: child),
    );
  }

  Widget _buildInfoRow(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String description,
  }) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: colorScheme.primary),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
