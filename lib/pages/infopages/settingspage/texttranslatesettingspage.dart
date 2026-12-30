import 'package:flutter/material.dart';
import '../../../function/infopagefun/settingspagefun.dart';

class TextTranslateSettingsPage extends StatefulWidget {
  const TextTranslateSettingsPage({super.key});

  @override
  State<TextTranslateSettingsPage> createState() =>
      _TextTranslateSettingsPageState();
}

class _TextTranslateSettingsPageState extends State<TextTranslateSettingsPage> {
  final TextEditingController secretIdController = TextEditingController();
  final TextEditingController secretKeyController = TextEditingController();
  final TextEditingController projectIdController = TextEditingController();
  final TextEditingController llmBaseUrlController = TextEditingController();
  final TextEditingController llmModelController = TextEditingController();
  final TextEditingController llmAPIKeyController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _obscureSecretKey = true;
  String _selectedType = 'aliyunmt';

  Future<void> loadtextfield() async {
    Map<String, dynamic> result = await loadtexttranslateconfig(context);
    if (result.isEmpty) return;
    if (!mounted) return;
    setState(() {
      secretIdController.text = result['accessKeyId'] ?? '';
      secretKeyController.text = result['accessKeySecret'] ?? '';
      _selectedType = result['translationType'] ?? 'aliyunmt';
      llmBaseUrlController.text = result['llmBaseUrl'] ?? '';
      llmModelController.text = result['llmModel'] ?? '';
      llmAPIKeyController.text = result['llmAPIKey'] ?? '';
      _selectedType = result['translationType'] ?? 'aliyunmt';
      // projectIdController.text = result['projectId'];
    });
  }

  @override
  void initState() {
    super.initState();
    loadtextfield();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    secretIdController.dispose();
    secretKeyController.dispose();
    projectIdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('翻译设置')),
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
                  Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(
                          Icons.translate_rounded,
                          color: colorScheme.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '配置翻译服务',
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '填写服务密钥以启用文本翻译',
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  _buildCard(
                    context,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          '阿里云机器翻译',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 18),
                        TextField(
                          controller: secretIdController,
                          decoration: const InputDecoration(
                            labelText: 'Access Key ID',
                            prefixIcon: Icon(Icons.person_outline_rounded),
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: secretKeyController,
                          obscureText: _obscureSecretKey,
                          decoration: InputDecoration(
                            labelText: 'Access Key Secret',
                            prefixIcon: const Icon(Icons.key_rounded),
                            border: const OutlineInputBorder(),
                            suffixIcon: IconButton(
                              tooltip: _obscureSecretKey ? '显示密钥' : '隐藏密钥',
                              onPressed: () => setState(
                                () => _obscureSecretKey = !_obscureSecretKey,
                              ),
                              icon: Icon(
                                _obscureSecretKey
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
                            onPressed: () async {
                              try {
                                await savetexttranslateconfig(
                                  secretId: secretIdController.text,
                                  secretKey: secretKeyController.text,
                                  llmAPIKey: llmAPIKeyController.text,
                                  llmBaseUrl: llmBaseUrlController.text,
                                  llmModel: llmModelController.text,
                                  selectedType: _selectedType,
                                  context: context,
                                );
                              } catch (e) {
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('错误: $e')),
                                );
                              }
                            },
                            icon: const Icon(Icons.save_outlined),
                            label: const Text('保存设置'),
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
                        _buildInfoRow(
                          context,
                          icon: Icons.cloud_outlined,
                          title: '关于阿里云翻译',
                          description: '请自行申请并填写相关密钥。个人版每月提供免费额度，通常足够日常使用。',
                        ),
                        const SizedBox(height: 18),
                        Divider(color: colorScheme.outlineVariant),
                        const SizedBox(height: 18),
                        _buildInfoRow(
                          context,
                          icon: Icons.auto_awesome_outlined,
                          title: '大模型翻译',
                          description:
                              '目前仅支持 OpenAI Compatible Chat Completions。',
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
                        Text(
                          '大模型配置',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 18),
                        TextField(
                          controller: llmBaseUrlController,
                          decoration: InputDecoration(
                            labelText: 'Base URL',
                            prefixIcon: Icon(Icons.link_rounded),
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: llmModelController,
                          decoration: InputDecoration(
                            labelText: 'Model',
                            prefixIcon: Icon(Icons.smart_toy_outlined),
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: llmAPIKeyController,
                          obscureText: true,
                          decoration: InputDecoration(
                            labelText: 'API Key',
                            prefixIcon: Icon(Icons.key_rounded),
                            border: OutlineInputBorder(),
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
                        Text(
                          '优先选择',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 18),
                        RadioMenuButton(
                          value: 'llm',
                          groupValue: _selectedType,
                          onChanged: (value) {
                            setState(() {
                              _selectedType = value ?? 'llm';
                            });
                          },
                          child: Text('大模型'),
                        ),
                        RadioMenuButton(
                          value: 'aliyunmt',
                          groupValue: _selectedType,
                          onChanged: (value) {
                            setState(() {
                              _selectedType = value ?? 'aliyunmt';
                            });
                          },

                          child: Text('阿里云机器翻译'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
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
