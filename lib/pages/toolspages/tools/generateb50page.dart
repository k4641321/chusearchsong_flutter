import 'dart:convert';
import 'dart:developer';
import 'package:chusearchsong_flutter/function/writeandreadfun.dart';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import '../../../function/toolsfun/generateb50fun/generateb50.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'dart:ui' as ui;
import 'package:file_picker/file_picker.dart';

class GenerateB50Page extends StatefulWidget {
  const GenerateB50Page({super.key});

  @override
  State<GenerateB50Page> createState() => _GenerateB50PageState();
}

class _GenerateB50PageState extends State<GenerateB50Page> {
  Widget image = Text('未生成或错误');
  Map<String, dynamic> songsData = {};
  Map<String, dynamic> playerdata = {};
  Map<String, dynamic> workingplayerdata = {};
  Map<String, dynamic> workingSongsData = {};
  List allscoredata = [];
  String? genreorversion;
  Map<String, dynamic> b50data = {};
  Map<String, dynamic> workingb50data = {};
  bool _generates10 = false;
  String _thunderboltb50 = '关';
  double _pixelRatio = 1.0;
  List versionlist = [];
  bool _newBest = true;
  int _scorecount = 50;
  Map<String, dynamic> historicalVersion =
      SongDataStore.instance.historicalVersion;
  int _selectedHistoricalVersion = 24000;
  bool _showoption = true;

  static const Map<String, String> _typeLabels = {
    'b50': 'B50',
    'random50': '随机B50',
    'fc30': 'FC50',
    'aj30': 'AJ50',
    '寸50': '寸50',
    '寸鸟50': '寸鸟50',
    '流派50': '流派50',
    '版本50': '版本50',
    '谱师50': '谱师50',
    '曲师50': '曲师50',
    '个人理论50': '个人理论50',
    '理论50': '理论50',
    'BN': 'BN',
    '世界末日50': '世界末日50',
    '版本区间50': '版本区间50',
    '历史版本50': '历史版本50',
  };

  static const List<String> _thunderboltOptions = ['关', '横着的', '竖着的'];

  Future<void> init() async {
    try {
      //加载曲目信息
      songsData = SongDataStore.instance.songsData;
      //加载玩家信息
      playerdata = SongDataStore.instance.playerInfoData;
      if (playerdata.isEmpty) {
        setState(() {
          b50Body = Text('玩家信息为空，请检查是否配置好落雪Token');
        });
        return;
      }
      //加载所有成绩
      allscoredata = SongDataStore.instance.playerAllScore;
      //加载b50数据
      b50data = SongDataStore.instance.playerB50Data;
      // print(b50data);
      workingplayerdata = Map.from(b50data);
    } catch (e, strack) {
      log('$e\n$strack');
    }
  }

  @override
  void initState() {
    super.initState();
    init();
  }

  final GlobalKey _globalKey = GlobalKey();

  Future<ui.Image?> captureWidget(GlobalKey key) async {
    final boundary =
        key.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return null;
    return await boundary.toImage(pixelRatio: _pixelRatio);
  }

  Widget b50Body = Text('未生成');
  String selectedType = 'b50';
  int? n50 = 0;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        titleSpacing: 20,
        title: Text(
          'B50生成',
          style: TextStyle(
            fontSize: 20,
            height: 1.2,
            fontWeight: FontWeight.w700,
            color: cs.onSurface,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Tooltip(
              message: _showoption ? '收起选项' : '展开选项',
              child: Material(
                color: cs.primary.withAlpha(24),
                borderRadius: BorderRadius.circular(12),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () {
                    setState(() {
                      _showoption = !_showoption;
                    });
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 8,
                    ),
                    child: Icon(
                      _showoption
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.tune_rounded,
                      size: 20,
                      color: cs.primary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          _buildNotice(cs),
          if (_showoption) _buildOptions(cs),
          Expanded(child: _buildPreview(cs)),
        ],
      ),
    );
  }

  Widget _buildNotice(ColorScheme cs) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 2, 12, 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: cs.primary.withAlpha(16),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: cs.primary.withAlpha(40), width: 0.8),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline_rounded, size: 15, color: cs.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '生成时请保证网络畅通，基本所有数据都是在线获取，请等待图片加载好再点击保存，'
                '要不然曲绘只有空白了，使用前请配置好落雪token，'
                '没生成好点击保存按钮只会保存一张未生成的文字',
                style: TextStyle(
                  fontSize: 11.5,
                  height: 1.35,
                  fontWeight: FontWeight.w500,
                  color: cs.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOptions(ColorScheme cs) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.3,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        child: Column(
          children: [
            _buildCard(
              cs,
              icon: Icons.category_outlined,
              title: '生成类型',
              badge: _typeLabels[selectedType] ?? selectedType,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [_buildTypeDropdown(cs), _buildSelectionInfo(cs)],
              ),
            ),
            const SizedBox(height: 10),
            _buildCard(
              cs,
              icon: Icons.tune_rounded,
              title: '生成选项',
              child: _buildGenerateOptions(cs),
            ),
            const SizedBox(height: 10),
            _buildCard(
              cs,
              icon: Icons.storage_rounded,
              title: '数据管理',
              child: Row(
                children: [
                  Expanded(
                    child: _buildActionTile(
                      cs,
                      icon: Icons.history_rounded,
                      title: '加载历史50',
                      subtitle: '长按可删除',
                      onTap: _loadHistory,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildActionTile(
                      cs,
                      icon: Icons.save_outlined,
                      title: '保存50',
                      subtitle: '存入本地',
                      onTap: _saveCurrentB50,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            _buildCard(
              cs,
              icon: Icons.auto_awesome_rounded,
              title: '生成与导出',
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _buildNumberField(
                          cs,
                          label: '清晰度',
                          initial: _pixelRatio.toString(),
                          decimal: true,
                          onChanged: (value) =>
                              _pixelRatio = double.tryParse(value) ?? 1.0,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildNumberField(
                          cs,
                          label: '非标准数量',
                          initial: _scorecount.toString(),
                          onChanged: (value) =>
                              _scorecount = int.tryParse(value) ?? 50,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _buildGenerateButton(cs),
                  const SizedBox(height: 10),
                  _buildSaveImageButton(cs),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCard(
    ColorScheme cs, {
    required IconData icon,
    required String title,
    String? badge,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: cs.surfaceContainerHigh.withAlpha(150),
        border: Border.all(color: cs.outlineVariant.withAlpha(40), width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: cs.primary.withAlpha(28),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, size: 16, color: cs.primary),
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14.5,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (badge != null) ...[
                const SizedBox(width: 8),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: cs.primary.withAlpha(30),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      badge,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        height: 1.2,
                        fontWeight: FontWeight.w700,
                        color: cs.primary,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _buildTypeDropdown(ColorScheme cs) {
    final InputDecorationTheme dropdownTheme = InputDecorationTheme(
      filled: true,
      fillColor: cs.surface.withAlpha(160),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: cs.primary.withAlpha(90), width: 1.2),
      ),
    );
    return Theme(
      data: Theme.of(context).copyWith(inputDecorationTheme: dropdownTheme),
      child: buildTypeDropdownMenu(
        onSelected: (value) {
          setState(() {
            selectedType = value;
          });
          if (selectedType == '流派50') {
            List<Widget> children = [];

            for (var i in songsData['genres']) {
              children.add(
                ListTile(
                  title: Text(i['genre']),
                  onTap: () {
                    genreorversion = i['genre'];
                    Navigator.of(context).pop();
                    if (mounted) setState(() {});
                  },
                ),
              );
            }
            showDialog(
              context: context,
              builder: (context) =>
                  SimpleDialog(title: Text('选择流派'), children: children),
            );
          } else if (selectedType == '版本50') {
            List<Widget> children = [];

            for (var i in songsData['versions']) {
              String title = i['title'];
              if (i['title'] != 'CHUNITHM') {
                title = (i['title'] as String).replaceAll('CHUNITHM', '');
              }
              children.add(
                ListTile(
                  title: Text(title),
                  onTap: () {
                    genreorversion = i['version'].toString();
                    Navigator.of(context).pop();
                    if (mounted) setState(() {});
                  },
                ),
              );
            }
            showDialog(
              context: context,
              builder: (context) =>
                  SimpleDialog(title: Text('选择版本'), children: children),
            );
          } else if (selectedType == '谱师50') {
            Set<String> designers = {};

            for (var i in songsData['songs']) {
              for (var j in i['difficulties']) {
                designers.add(j['note_designer']);
              }
            }
            showModalBottomSheet(
              context: context,
              builder: (context) => NoteDesignerOrArtist(
                fun: (value) {
                  genreorversion = value;
                  Navigator.of(context).pop();
                  if (mounted) setState(() {});
                },
                notedesignerorartist: designers,
              ),
            );
          } else if (selectedType == '曲师50') {
            Set<String> artist = {};

            for (var i in songsData['songs']) {
              artist.add(i['artist']);
            }
            showModalBottomSheet(
              context: context,
              builder: (context) => NoteDesignerOrArtist(
                fun: (value) {
                  genreorversion = value;
                  Navigator.of(context).pop();
                  if (mounted) setState(() {});
                },
                notedesignerorartist: artist,
              ),
            );
          } else if (selectedType == 'BN') {
            final controller = TextEditingController();
            showDialog(
              context: context,
              builder: (context) => AlertDialog(
                title: Text('输入数量'),
                content: TextField(controller: controller),
                actions: [
                  TextButton(
                    onPressed: () {
                      n50 = int.tryParse(controller.text);
                      Navigator.of(context).pop();
                      if (mounted) setState(() {});
                    },
                    child: Text('确定'),
                  ),
                ],
              ),
            );
          } else if (selectedType == '版本区间50') {
            showDialog(
              context: context,
              builder: (dialogContext) => StatefulBuilder(
                builder: (dialogContext, setDialogState) {
                  return AlertDialog(
                    title: Text('选择版本区间'),
                    content: SizedBox(
                      width: double.maxFinite,
                      child: ListView(
                        shrinkWrap: true,
                        children: [
                          for (var i in songsData['versions'])
                            CheckboxListTile(
                              title: Text(
                                i['title'] == 'CHUNITHM'
                                    ? i['title']
                                    : (i['title'] as String).replaceAll(
                                        'CHUNITHM',
                                        '',
                                      ),
                              ),
                              value: versionlist.contains(
                                i['version'].toString(),
                              ),
                              onChanged: (checked) {
                                setDialogState(() {
                                  final v = i['version'].toString();
                                  if (checked == true) {
                                    versionlist.add(v);
                                  } else {
                                    versionlist.remove(v);
                                  }
                                });
                              },
                            ),
                        ],
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () {
                          Navigator.of(dialogContext).pop();
                          if (mounted) setState(() {});
                        },
                        child: Text('确定'),
                      ),
                    ],
                  );
                },
              ),
            );
          } else if (selectedType == "历史版本50") {
            List<Widget> children = [];
            for (var i in historicalVersion.keys) {
              children.add(
                ListTile(
                  title: Text(i),
                  onTap: () {
                    _selectedHistoricalVersion = historicalVersion[i];
                    Navigator.pop(context);
                    if (mounted) setState(() {});
                  },
                ),
              );
            }
            showDialog(
              context: context,
              builder: (context) => SimpleDialog(children: children),
            );
          }
        },
      ),
    );
  }

  Widget _buildSelectionInfo(ColorScheme cs) {
    String? info;
    if (selectedType == 'BN') {
      info = '数量：${n50 ?? 0}';
    } else if (selectedType == '版本区间50') {
      info = '已选 ${versionlist.length} 个版本';
    } else if (selectedType == '历史版本50') {
      String? name;
      for (final entry in historicalVersion.entries) {
        if (entry.value == _selectedHistoricalVersion) {
          name = entry.key;
          break;
        }
      }
      info = '当前：${name ?? _selectedHistoricalVersion}';
    } else if (const ['流派50', '版本50', '谱师50', '曲师50'].contains(selectedType) &&
        genreorversion != null) {
      info = '已选：$genreorversion';
    }
    if (info == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        children: [
          Icon(Icons.check_circle_outline_rounded, size: 14, color: cs.primary),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              info,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                height: 1.2,
                fontWeight: FontWeight.w600,
                color: cs.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGenerateOptions(ColorScheme cs) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _buildFilterChip(
              cs,
              icon: Icons.layers_outlined,
              label: '带S10生成',
              selected: _generates10,
              onTap: () {
                setState(() {
                  _generates10 = !_generates10;
                });
              },
            ),
            _buildFilterChip(
              cs,
              icon: Icons.trending_up_rounded,
              label: 'New Best',
              selected: _newBest,
              onTap: () {
                setState(() {
                  _newBest = !_newBest;
                });
              },
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Text(
              '雷霆50',
              style: TextStyle(
                fontSize: 12.5,
                height: 1.2,
                fontWeight: FontWeight.w600,
                color: cs.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: cs.surface.withAlpha(160),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    for (final option in _thunderboltOptions)
                      Expanded(
                        child: _buildSegmentButton(
                          cs,
                          label: option,
                          selected: _thunderboltb50 == option,
                          onTap: () {
                            setState(() {
                              _thunderboltb50 = option;
                            });
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildFilterChip(
    ColorScheme cs, {
    required IconData icon,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            color: selected
                ? cs.primary.withAlpha(30)
                : cs.surface.withAlpha(140),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected
                  ? cs.primary.withAlpha(90)
                  : cs.outlineVariant.withAlpha(50),
              width: 0.8,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  selected ? Icons.check_circle_rounded : icon,
                  size: 15,
                  color: selected ? cs.primary : cs.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.2,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: selected ? cs.primary : cs.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSegmentButton(
    ColorScheme cs, {
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: selected ? cs.primary : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Center(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                height: 1.2,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                color: selected ? cs.onPrimary : cs.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionTile(
    ColorScheme cs, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            color: cs.surface.withAlpha(140),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: cs.outlineVariant.withAlpha(50),
              width: 0.8,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: cs.primary.withAlpha(24),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 16, color: cs.primary),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          height: 1.2,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          height: 1.2,
                          fontWeight: FontWeight.w500,
                          color: cs.onSurfaceVariant.withAlpha(200),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNumberField(
    ColorScheme cs, {
    required String label,
    required String initial,
    required ValueChanged<String> onChanged,
    bool decimal = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            height: 1.2,
            fontWeight: FontWeight.w600,
            color: cs.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          initialValue: initial,
          onChanged: onChanged,
          keyboardType: TextInputType.numberWithOptions(decimal: decimal),
          style: const TextStyle(
            fontSize: 13.5,
            height: 1.25,
            fontWeight: FontWeight.w600,
          ),
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: cs.surface.withAlpha(160),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 11,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: cs.primary.withAlpha(90),
                width: 1.2,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGenerateButton(ColorScheme cs) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [cs.primary, cs.primary.withAlpha(215)],
        ),
        boxShadow: [
          BoxShadow(
            color: cs.primary.withAlpha(60),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: FilledButton.icon(
        onPressed: _generate,
        icon: const Icon(Icons.auto_awesome_rounded, size: 18),
        label: const Text('点击生成B50'),
        style: FilledButton.styleFrom(
          backgroundColor: Colors.transparent,
          foregroundColor: cs.onPrimary,
          shadowColor: Colors.transparent,
          elevation: 0,
          minimumSize: const Size.fromHeight(46),
          padding: const EdgeInsets.symmetric(vertical: 12),
          textStyle: const TextStyle(
            fontSize: 14,
            height: 1.2,
            fontWeight: FontWeight.w700,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }

  Widget _buildSaveImageButton(ColorScheme cs) {
    return OutlinedButton.icon(
      onPressed: _saveImage,
      icon: const Icon(Icons.download_rounded, size: 18),
      label: const Text('保存图片'),
      style: OutlinedButton.styleFrom(
        foregroundColor: cs.primary,
        side: BorderSide(color: cs.primary.withAlpha(60), width: 0.9),
        minimumSize: const Size.fromHeight(44),
        padding: const EdgeInsets.symmetric(vertical: 11),
        textStyle: const TextStyle(
          fontSize: 13.5,
          height: 1.2,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  Future<void> _generate() async {
    if ((selectedType == '流派50' || selectedType == '版本50') &&
        genreorversion == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('请先选择${selectedType == '流派50' ? '流派' : '版本'}')),
      );
      return;
    }
    setState(() {
      b50Body = Text('生成中...');
    });
    try {
      workingb50data = json.decode(json.encode(b50data));
      workingplayerdata = json.decode(json.encode(playerdata));
      workingSongsData = json.decode(json.encode(songsData));
      Widget? result = await selectb50(
        b50type: selectedType,
        context: context,
        songsData: workingSongsData,
        playerdata: workingplayerdata,
        allscoredata: allscoredata,
        genre: genreorversion,
        generateS10: _generates10,
        b50data: workingb50data,
        n50: n50,
        thunderboltb50: _thunderboltb50,
        versionList: versionlist,
        shownewbest: _newBest,
        scorecount: _scorecount,
        historicalVersion: _selectedHistoricalVersion,
      );
      if (!mounted) return;
      setState(() {
        b50Body = result ?? Text('生成失败，可能没结果');
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('完成')));
    } catch (e, strack) {
      log('$e\n$strack', name: 'generateb50page.dart', level: 1000);
      if (!mounted) return;
      setState(() {
        b50Body = Text('生成失败，请检查是否配置好落雪Token\n $e\n$strack');
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('生成失败')));
    }
  }

  Future<void> _saveImage() async {
    bool dialogShown = false;
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const _SavingDialog(),
      );
      dialogShown = true;
      final image = await captureWidget(_globalKey);
      if (image == null) return;
      final byteData = await image.toByteData(
        format: ui.ImageByteFormat.rawStraightRgba,
      );
      if (byteData == null) return;

      final decoded = img.Image.fromBytes(
        width: image.width,
        height: image.height,
        bytes: byteData.buffer,
        numChannels: 4,
      );

      Map<String, dynamic> config = await (await ReadData.create())
          .readConfig();
      late Uint8List? imageBytes;
      switch (config['generatesettings']?['preferredformat']) {
        case '.jpg':
          imageBytes = img.encodeJpg(decoded, quality: 100);
        case ".png":
          imageBytes = img.encodePng(decoded);
        case ".webp":
          imageBytes = img.encodeWebP(decoded, quality: 100);
        default:
          imageBytes = img.encodePng(decoded);
      }

      if (!mounted) return;

      await FilePicker.saveFile(
        dialogTitle: '保存50',
        fileName:
            'b50.${config['generatesettings']?['preferredformat'] ?? '.png'}',
        bytes: imageBytes,
        type: FileType.custom,
        allowedExtensions: [
          '${config['generatesettings']?['preferredformat'] ?? 'png'}',
        ],
      );
    } catch (e, s) {
      log('$e', name: 'generateb50page.dart', level: 1000);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('错误：$e\n$s')));
      }
    } finally {
      if (dialogShown && mounted) Navigator.of(context).pop();
    }
  }

  Future<void> _loadHistory() async {
    Map<String, dynamic> b50history = await (await ReadData.create())
        .readB50History();
    List<Widget> list = [];
    for (var i in b50history.keys.toList()) {
      list.add(
        ListTile(
          title: Text(i),
          onTap: () {
            b50data = b50history[i];
            Navigator.of(context).pop();
          },
          onLongPress: () async {
            bool? isConfirmed = await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: Text('是否删除'),
                actions: [
                  TextButton(
                    child: Text('取消'),
                    onPressed: () => Navigator.of(context).pop(false),
                  ),
                  TextButton(
                    child: Text('确定'),
                    onPressed: () => Navigator.of(context).pop(true),
                  ),
                ],
              ),
            );

            if (isConfirmed == true) {
              b50history.remove(i);
              await (await WriteData.create()).writeB50History(b50history);
              if (!mounted) return;
              Navigator.of(context).pop();
            }
          },
        ),
      );
    }
    if (list.isEmpty) {
      list.add(ListTile(title: Text('无历史数据')));
    }
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (context) => SimpleDialog(title: Text('选择历史50'), children: list),
    );
  }

  Future<void> _saveCurrentB50() async {
    String name = DateTime.now().toString();
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('输入名字'),
        content: TextFormField(
          initialValue: name,
          onChanged: (value) => name = value,
        ),
        actions: [
          TextButton(
            child: Text('取消'),
            onPressed: () {
              Navigator.of(context).pop();
            },
          ),
          TextButton(
            child: Text('确定'),
            onPressed: () async {
              final NavigatorState navigator = Navigator.of(context);
              Map<String, dynamic> b50history = await (await ReadData.create())
                  .readB50History();
              b50history[name] = b50data;
              await (await WriteData.create()).writeB50History(b50history);
              navigator.pop();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildPreview(ColorScheme cs) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: cs.surface.withAlpha(110),
          border: Border.all(
            color: cs.outlineVariant.withAlpha(40),
            width: 0.8,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
              child: Row(
                children: [
                  Icon(Icons.image_outlined, size: 15, color: cs.primary),
                  const SizedBox(width: 6),
                  Text(
                    '预览',
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                      color: cs.onSurface,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '双指缩放 / 拖动查看',
                    style: TextStyle(
                      fontSize: 10.5,
                      height: 1.2,
                      fontWeight: FontWeight.w500,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: InteractiveViewer(
                minScale: 0.1,
                maxScale: 5,
                constrained: false,
                boundaryMargin: const EdgeInsets.all(double.infinity),
                child: RepaintBoundary(
                  key: _globalKey,
                  child: Theme(
                    data: Theme.of(context).copyWith(
                      textTheme: Theme.of(
                        context,
                      ).textTheme.apply(fontFamily: 'AlibabaPuHuiTi'),
                    ),
                    child: b50Body,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SavingDialog extends StatelessWidget {
  const _SavingDialog();

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    return PopScope(
      canPop: false,
      child: Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
          decoration: BoxDecoration(
            color: cs.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: cs.outlineVariant.withAlpha(40),
              width: 0.8,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: cs.primary,
                ),
              ),
              const SizedBox(width: 14),
              Text(
                '正在生成图片…',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.2,
                  fontWeight: FontWeight.w600,
                  color: cs.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
