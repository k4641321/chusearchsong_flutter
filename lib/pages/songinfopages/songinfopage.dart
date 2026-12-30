import 'dart:developer';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:chusearchsong_flutter/function/aliyunapi/texttranslate.dart';
import 'package:chusearchsong_flutter/function/writeandreadfun.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:file_picker/file_picker.dart';

import '../../function/commonfun.dart';
import '../../function/songinfofun/songinfopagefun.dart';
import './songshareviewpage.dart';
import 'musicpage.dart';

class SongInfoPage extends StatefulWidget {
  final Map<String, dynamic> songbasedata;
  final String versionname;
  final int originid;
  final List<Widget> alias;

  const SongInfoPage({
    super.key,
    required this.songbasedata,
    required this.versionname,
    required this.originid,
    required this.alias,
  });

  @override
  State<SongInfoPage> createState() => _SongInfoPageState();
}

class _SongInfoPageState extends State<SongInfoPage> {
  IconData icon = Icons.favorite_border;
  final ScrollController _scrollController = ScrollController();
  List<Widget> relatedCollectibles = [];
  List<Widget> information = [];
  Widget worldsendinformation = const SizedBox.shrink();
  Widget? difficultyChartInfo;
  Widget translationtext = const SizedBox.shrink();
  bool _showBackToTop = false;

  //添加收藏
  Future<void> _add() async {
    try {
      Map<String, dynamic> favoriteSongs = await (await ReadData.create())
          .readFavoriteSongs();

      if (!mounted) return;
      List<Widget> children = [];
      for (var i in favoriteSongs.keys.toList()) {
        children.add(
          ListTile(
            title: Text(i),
            onTap: () async {
              try {
                if (!(favoriteSongs[i] as List).contains(
                  widget.songbasedata['id'],
                )) {
                  favoriteSongs[i].add(widget.songbasedata['id']);
                } else {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text('已添加过该曲目')));
                  return;
                }
                await (await WriteData.create()).writeFavoriteSongs(
                  favoriteSongs,
                );
                _buttonIcon();
                if (!mounted) return;
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text('成功')));
                Navigator.pop(context);
              } catch (e, strack) {
                log('$e\n$strack');
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text('错误：$e\n$strack')));
              }
            },
          ),
        );
      }
      children.add(
        ListTile(
          title: Text('+', textAlign: TextAlign.center),
          onTap: () {
            try {
              final TextEditingController controller = TextEditingController();
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: Text('输入名称'),
                  content: TextField(controller: controller),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text('取消'),
                    ),
                    TextButton(
                      onPressed: () async {
                        Map<String, dynamic> favoriteListSongs =
                            await (await ReadData.create()).readFavoriteSongs();
                        List favoriteListSongKeys = favoriteListSongs.keys
                            .toList();
                        if (favoriteListSongKeys.contains(controller.text)) {
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(
                            context,
                          ).showSnackBar(SnackBar(content: Text('已存在相同文件')));

                          Navigator.pop(context);
                          return;
                        }
                        favoriteListSongs[controller.text] = [];
                        favoriteListSongs[controller.text].add(
                          widget.songbasedata['id'],
                        );
                        await (await WriteData.create()).writeFavoriteSongs(
                          favoriteListSongs,
                        );
                        if (!context.mounted) return;
                        _buttonIcon();
                        Navigator.pop(context);
                        Navigator.pop(context);
                      },
                      child: Text('确定'),
                    ),
                  ],
                ),
              );
            } catch (e, strack) {
              log('$e\n$strack');
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text('错误：$e\n$strack')));
            }
          },
        ),
      );
      await showDialog(
        context: context,
        builder: (context) =>
            SimpleDialog(title: Text('选择收藏夹'), children: children),
      );
    } catch (e, strack) {
      log('$e\n$strack', name: 'songinfopage', level: 1000);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('添加失败\n$e\n$strack')));
    }
  }

  //移除收藏
  Future<void> _remove() async {
    try {
      Map<String, dynamic> favoriteSongs = await (await ReadData.create())
          .readFavoriteSongs();
      List<Widget> children = [];

      for (var i in favoriteSongs.keys.toList()) {
        if ((favoriteSongs[i] as List).contains(widget.songbasedata['id'])) {
          children.add(
            ListTile(
              title: Text(i),
              onTap: () async {
                favoriteSongs[i].remove(widget.songbasedata['id']);
                await (await WriteData.create()).writeFavoriteSongs(
                  favoriteSongs,
                );
                if (!mounted) return;
                setState(() {
                  icon = Icons.favorite_border;
                });
                if (!mounted) return;
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text('成功')));
                Navigator.pop(context);
              },
            ),
          );
        }
      }
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (context) =>
            SimpleDialog(title: Text('选择删除的文件夹'), children: children),
      );
    } catch (e, strack) {
      log('$e\n$strack', name: 'songinfopage', level: 1000);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('删除失败\n$e\n$strack')));
    }
  }

  //收藏按钮状态
  Future<void> _buttonIcon() async {
    try {
      Map<String, dynamic> favoriteSongs = await (await ReadData.create())
          .readFavoriteSongs();
      bool isFavorite = false;

      for (var i in favoriteSongs.keys.toList()) {
        if ((favoriteSongs[i] as List).contains(widget.songbasedata['id'])) {
          isFavorite = true;
          log('已收藏');
        }
      }

      if (!mounted) return;

      setState(() {
        icon = isFavorite ? Icons.favorite : Icons.favorite_border;
      });
    } catch (e) {
      log('错误', name: 'songinfopage', level: 1000);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('检查收藏状态失败')));
    }
  }

  //加载收藏品
  Future<void> loadrelatedCollectibles() async {
    List<Widget> result = await returnRelatedCollectibles(
      id: widget.songbasedata['id'],
      context: context,
    );
    if (!mounted) return;
    setState(() {
      relatedCollectibles = result;
    });
  }

  //加载歌曲其余信息
  Future<void> loadinformation() async {
    List<Widget> result = await returnSongInformation(
      // songid: widget.songbasedata['id'],
      songbasedata: widget.songbasedata,
      context: context,
    );
    if (!mounted) return;
    setState(() {
      information = result;
    });
  }

  //加载世界末日信息
  Future<void> loadworldsendinformation({
    required Map<String, dynamic> songbasedata,
  }) async {
    final List<Widget> rows = [];
    final List songInfoDiffs = songbasedata['difficulties'];

    final kanji = songInfoDiffs.lastWhere(
      (d) => d.keys.contains('kanji'),
      orElse: () => null,
    );
    if (kanji != null) {
      final kanjiText = kanji['kanji'];
      rows.add(
        songInfoInfoRow(
          context,
          icon: Icons.tune,
          label: '谱面属性',
          value: kanjiText.toString(),
          onLongPress: () =>
              copytext(text: kanjiText.toString(), context: context),
        ),
      );
    }

    final star = songInfoDiffs.lastWhere(
      (d) => d.keys.contains('star'),
      orElse: () => null,
    );
    if (star != null) {
      rows.add(
        songInfoInfoRow(
          context,
          icon: Icons.star,
          label: '星数',
          value: star['star'].toString(),
        ),
      );
    }

    if (rows.isEmpty) return;
    final Widget card = songInfoSectionCard(
      context,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          songInfoSectionHeader(
            context,
            icon: Icons.auto_awesome,
            title: "World's End 信息",
          ),
          ...rows,
        ],
      ),
    );
    if (!mounted) return;
    setState(() {
      worldsendinformation = card;
    });
  }

  //加载谱面信息与成绩
  Future<void> loadChartInfoAndSocre() async {
    try {
      Widget result = await returnChartInfoAndSocre(
        songbasedata: widget.songbasedata,
        color: Theme.of(context).colorScheme.secondaryContainer,
        context: context,
      );
      if (!mounted) return;
      setState(() {
        difficultyChartInfo = result;
      });
    } catch (e, strack) {
      log('$e \n $strack', name: 'songinfopage.dart', level: 1000);
      if (!mounted) return;
      setState(() {
        difficultyChartInfo = songInfoSectionCard(
          context,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              songInfoSectionHeader(
                context,
                icon: Icons.grid_view_rounded,
                title: '难度与成绩',
              ),
              songInfoEmptyHint(context, '加载失败\n$e'),
            ],
          ),
        );
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _buttonIcon();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      loadinformation();
      loadrelatedCollectibles();
      loadworldsendinformation(songbasedata: widget.songbasedata);
      loadChartInfoAndSocre();
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final bool show = _scrollController.offset > 420;
    if (show == _showBackToTop || !mounted) return;
    setState(() {
      _showBackToTop = show;
    });
  }

  static const Map<int, String> _difficultyNames = {
    0: 'Basic',
    1: 'Advanced',
    2: 'Expert',
    3: 'Master',
    4: 'Ultimate',
    5: "World's End",
  };

  //前往B站搜索谱面确认
  Future<void> _searchBilibili() async {
    try {
      final List<Widget> difflist = [];
      for (var i in widget.songbasedata['difficulties']) {
        final String? name = _difficultyNames[i['difficulty']];
        if (name == null) continue;
        difflist.add(
          ListTile(
            dense: true,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            leading: Icon(
              Icons.music_note,
              size: 18,
              color: songInfoDifficultyColor(i['difficulty'] as int?),
            ),
            title: Text(
              name,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: songInfoDifficultyColor(i['difficulty'] as int?),
              ),
            ),
            trailing: Text(
              '${i['level'] ?? ''}',
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            onTap: () => Navigator.of(context).pop(name),
          ),
        );
      }
      if (difflist.isEmpty) return;

      final String? selectdiff = await showDialog<String>(
        context: context,
        builder: (context) {
          return AlertDialog(
            title: const Text('选择难度'),
            contentPadding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
            content: SizedBox(
              width: 260,
              child: ListView(shrinkWrap: true, children: difflist),
            ),
          );
        },
      );
      if (selectdiff == null) return;

      final Uri url = Uri.parse(
        'bilibili://search?keyword=${Uri.encodeQueryComponent('${widget.songbasedata['title']} $selectdiff 谱面确认')}',
      );
      if (await canLaunchUrl(url)) {
        await launchUrl(url);
      } else {
        throw Exception('Could not launch $url');
      }
    } catch (e, strack) {
      log('$e\n$strack', name: 'songinfopage', level: 1000);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('打开B站失败')));
    }
  }

  //翻译歌曲标题
  Future<void> _translateTitle() async {
    final ColorScheme cs = Theme.of(context).colorScheme;
    try {
      final String result = await translateText(widget.songbasedata['title']);
      if (!mounted) return;
      setState(() {
        translationtext = songInfoSectionCard(
          context,
          tint: cs.primary,
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.translate, size: 16, color: cs.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  result,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.35,
                    color: cs.onSurface,
                  ),
                ),
              ),
            ],
          ),
        );
      });
    } catch (e, strack) {
      log('$e\n$strack', name: 'songinfopage', level: 1000);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('翻译失败')));
    }
  }

  //分享歌曲
  void _openShare() {
    try {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) =>
              Songshareviewpage(songid: widget.songbasedata['id']),
        ),
      );
    } catch (e) {
      log('错误$e', name: 'songinfopage.dart', level: 1000);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('分享失败')));
    }
  }

  //收藏操作
  void _showFavoriteDialog() {
    showDialog(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text('收藏操作'),
        children: [
          ListTile(
            leading: const Icon(Icons.add),
            title: const Text('添加到收藏夹'),
            onTap: () {
              _add();
              Navigator.of(dialogContext).pop();
            },
          ),
          ListTile(
            leading: const Icon(Icons.remove),
            title: const Text('从收藏夹移除'),
            onTap: () {
              _remove();
              Navigator.of(dialogContext).pop();
            },
          ),
        ],
      ),
    );
  }

  Widget _appBarAction({
    required IconData actionIcon,
    required String tooltip,
    required VoidCallback onTap,
    Color? tint,
  }) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final Color foreground = tint ?? cs.primary;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 8),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onTap,
        iconSize: 20,
        style: IconButton.styleFrom(
          backgroundColor: foreground.withValues(alpha: 0.10),
          foregroundColor: foreground,
        ),
        icon: Icon(actionIcon),
      ),
    );
  }

  Future<void> _saveJacket(String url) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      final http.Response response = await http.get(Uri.parse(url));
      if (response.statusCode != 200 || response.bodyBytes.isEmpty) {
        throw Exception('HTTP ${response.statusCode}');
      }
      final String? savedPath = await FilePicker.saveFile(
        dialogTitle: '保存封面',
        fileName: '${widget.originid}.png',
        type: FileType.image,
        bytes: response.bodyBytes,
      );
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(kIsWeb || savedPath != null ? '封面已保存' : '已取消保存'),
        ),
      );
    } catch (e, strack) {
      debugPrint('保存封面失败：$e\n$strack');
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text('保存封面失败\n$e')));
    }
  }

  //顶部封面：点击进入播放页
  Widget _jacket(BuildContext context, {required bool isDark}) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final String url =
        'https://assets2.lxns.net/chunithm/jacket/${widget.originid}.png';
    final Color tint = isDark
        ? Colors.black.withValues(alpha: 0.3)
        : Colors.white.withValues(alpha: 0.3);
    final BlendMode blend = isDark ? BlendMode.darken : BlendMode.lighten;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) =>
                PlayMusic(song: widget.songbasedata, songid: widget.originid),
          ),
        );
      },
      onLongPress: () => _saveJacket(url),
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                radius: 1.05,
                colors: [
                  cs.primary.withValues(alpha: isDark ? 0.26 : 0.14),
                  cs.surface,
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, kToolbarHeight + 12, 24, 18),
            child: Center(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final double width = constraints.maxWidth.isFinite
                      ? constraints.maxWidth
                      : 260;
                  final double size = (width - 120).clamp(140.0, 236.0);
                  return SizedBox(
                    width: size,
                    height: size,
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(22),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(
                                    alpha: isDark ? 0.55 : 0.20,
                                  ),
                                  blurRadius: 26,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(22),
                              child: kIsWeb
                                  ? Image.network(
                                      url,
                                      color: tint,
                                      colorBlendMode: blend,
                                      fit: BoxFit.cover,
                                      errorBuilder:
                                          (context, error, stackTrace) {
                                            return const Center(
                                              child: Text('图片加载失败'),
                                            );
                                          },
                                    )
                                  : CachedNetworkImage(
                                      imageUrl: url,
                                      color: tint,
                                      colorBlendMode: blend,
                                      fit: BoxFit.cover,
                                      errorWidget:
                                          (context, error, stackTrace) {
                                            return const Center(
                                              child: Text('图片加载失败'),
                                            );
                                          },
                                    ),
                            ),
                          ),
                        ),
                        Positioned(
                          right: 8,
                          bottom: 8,
                          child: Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.45),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.play_arrow_rounded,
                              size: 20,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 64,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [cs.surface.withValues(alpha: 0), cs.surface],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  //曲名 / 曲师 / 关键标签
  Widget _titleBlock(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final Map<String, dynamic> data = widget.songbasedata;
    return songInfoSectionCard(
      context,
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${data['title'] ?? ''}',
            style: TextStyle(
              fontSize: 19,
              height: 1.28,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.2,
              color: cs.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.mic_none, size: 15, color: cs.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${data['artist'] ?? '未知曲师'}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13.5, color: cs.onSurfaceVariant),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              songInfoPill(context, text: '分类 · ${data['genre'] ?? '未知'}'),
              songInfoPill(context, text: '版本 · ${widget.versionname}'),
              songInfoPill(context, text: 'BPM · ${data['bpm'] ?? '?'}'),
            ],
          ),
        ],
      ),
    );
  }

  //主要操作
  Widget _actionRow(BuildContext context) {
    return songInfoActionBar(
      context,
      const [
        SongInfoAction(
          icon: Icons.smart_display_outlined,
          label: 'B站谱面确认',
          primary: true,
        ),
        SongInfoAction(icon: Icons.translate, label: '翻译标题'),
        SongInfoAction(icon: Icons.copy_all_outlined, label: '复制曲名'),
        SongInfoAction(icon: Icons.ios_share, label: '分享'),
      ],
      (index) {
        switch (index) {
          case 0:
            _searchBilibili();
          case 1:
            _translateTitle();
          case 2:
            copytext(text: '${widget.songbasedata['title']}', context: context);
          case 3:
            _openShare();
        }
      },
    );
  }

  //曲目资料：基础字段 + 接口补充字段
  Widget _infoCard(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final Map<String, dynamic> data = widget.songbasedata;

    Widget row({
      required IconData rowIcon,
      required String label,
      required String value,
    }) {
      return songInfoInfoRow(
        context,
        icon: rowIcon,
        label: label,
        value: value,
        onLongPress: () => copytext(text: value, context: context),
      );
    }

    final List<Widget> extra = information.isEmpty
        ? [songInfoLoadingHint(context, '加载中…')]
        : information;

    return songInfoSectionCard(
      context,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          songInfoSectionHeader(
            context,
            icon: Icons.description_outlined,
            title: '曲目资料',
          ),
          row(rowIcon: Icons.tag, label: '落雪 id', value: '${data['id']}'),
          row(
            rowIcon: Icons.music_note_outlined,
            label: '曲名',
            value: '${data['title']}',
          ),
          row(
            rowIcon: Icons.category_outlined,
            label: '分类',
            value: '${data['genre']}',
          ),
          row(rowIcon: Icons.update, label: '版本', value: widget.versionname),
          row(rowIcon: Icons.speed, label: 'BPM', value: '${data['bpm']}'),
          row(
            rowIcon: Icons.person_outline,
            label: '曲师',
            value: '${data['artist']}',
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Divider(
              height: 1,
              color: cs.outlineVariant.withValues(alpha: 0.5),
            ),
          ),
          ...extra,
        ],
      ),
    );
  }

  //别名标签
  Widget _aliasCard(BuildContext context) {
    return songInfoTagSection(
      context,
      icon: Icons.sell_outlined,
      title: '别名',
      children: widget.alias.isEmpty
          ? [songInfoEmptyHint(context, '暂无别名')]
          : widget.alias,
    );
  }

  //关联收藏品
  Widget _relatedCard(BuildContext context) {
    return songInfoSectionCard(
      context,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          songInfoSectionHeader(
            context,
            icon: Icons.collections_bookmark_outlined,
            title: '关联收藏品',
          ),
          if (relatedCollectibles.isEmpty)
            songInfoLoadingHint(context, '加载中…')
          else
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: relatedCollectibles,
            ),
        ],
      ),
    );
  }

  //谱面难度与成绩
  Widget _chartCard(BuildContext context) {
    return difficultyChartInfo ??
        songInfoSectionCard(
          context,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              songInfoSectionHeader(
                context,
                icon: Icons.grid_view_rounded,
                title: '难度与成绩',
              ),
              songInfoLoadingHint(context, '正在加载谱面信息…'),
            ],
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool isFavorite = icon == Icons.favorite;

    return Scaffold(
      backgroundColor: cs.surface,
      floatingActionButton: _showBackToTop
          ? FloatingActionButton.small(
              tooltip: '回到顶部',
              onPressed: () {
                _scrollController.animateTo(
                  0,
                  duration: const Duration(milliseconds: 420),
                  curve: Curves.easeOutCubic,
                );
              },
              child: const Icon(Icons.vertical_align_top_rounded),
            )
          : null,
      body: Scrollbar(
        controller: _scrollController,
        child: CustomScrollView(
          controller: _scrollController,
          slivers: [
            SliverAppBar(
              backgroundColor: cs.surface,
              surfaceTintColor: Colors.transparent,
              scrolledUnderElevation: 0,
              elevation: 0,
              expandedHeight: 320,
              pinned: true,
              title: autoMarqueeText('${widget.songbasedata['title']}'),
              flexibleSpace: FlexibleSpaceBar(
                collapseMode: CollapseMode.parallax,
                background: _jacket(context, isDark: isDark),
              ),
              actions: [
                _appBarAction(
                  actionIcon: icon,
                  tooltip: isFavorite ? '已收藏' : '未收藏',
                  onTap: _showFavoriteDialog,
                  tint: isFavorite ? cs.error : null,
                ),
                const SizedBox(width: 6),
              ],
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _titleBlock(context),
                    _actionRow(context),
                    translationtext,
                    _infoCard(context),
                    _aliasCard(context),
                    _relatedCard(context),
                    worldsendinformation,
                    _chartCard(context),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
