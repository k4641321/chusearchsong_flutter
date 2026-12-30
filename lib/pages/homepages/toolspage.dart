import 'package:chusearchsong_flutter/function/writeandreadfun.dart';
import 'package:chusearchsong_flutter/pages/toolspages/information/coursepage.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:chusearchsong_flutter/pages/toolspages/information/brandprogresspage/brandprogresspage.dart';
import 'package:chusearchsong_flutter/pages/toolspages/information/chunithmnewspage.dart';
import 'package:chusearchsong_flutter/pages/toolspages/information/linkedversepage/linkedversepage.dart';
import 'package:chusearchsong_flutter/pages/toolspages/other/generateimages/generateimagesindexpage.dart';
import 'package:chusearchsong_flutter/pages/toolspages/tools/chuqinturntablepage.dart';
import 'package:chusearchsong_flutter/pages/toolspages/tools/friendbattlepage.dart';
import 'package:chusearchsong_flutter/pages/toolspages/tools/overpowercalculationpage.dart';
import 'package:chusearchsong_flutter/pages/toolspages/information/ratingcalculationmethodpage.dart';
import 'package:chusearchsong_flutter/pages/toolspages/information/nearcademap.dart';
import 'package:chusearchsong_flutter/pages/toolspages/tools/overpowerprogress.dart';
import 'package:chusearchsong_flutter/pages/toolspages/tools/searchsongzxzrpage/searchsongzxzrpage.dart';
import 'package:chusearchsong_flutter/pages/toolspages/tools/songrecommendationpage.dart';
import 'package:chusearchsong_flutter/pages/toolspages/tools/variousrankingspage.dart';
import 'package:chusearchsong_flutter/pages/toolspages/tools/viewallgradespage.dart';
import '../../function/toolsfun/ratingtrendpagefun.dart';
import '../toolspages/tools/ratingcalculatorpage.dart';
import 'package:flutter/material.dart';
import '../toolspages/information/rankcolorpage.dart';
import '../toolspages/information/rankinfopage.dart';
import '../toolspages/tools/scorecalculationpage.dart';
import '../toolspages/information/searchlobbypage.dart';
import '../toolspages/tools/randommusicpage/randommusicpage.dart';
import '../toolspages/information/searchcollectibles/searchcollectiblespage.dart';
import '../toolspages/tools/faulttoterantcomputationpage.dart';
import '../toolspages/information/ratingtrendpages.dart';
import '../toolspages/tools/updatescorepage.dart';
import '../toolspages/tools/generateb50page.dart';
import '../toolspages/information/playerinfopage.dart';
import '../toolspages/tools/levelcompletionprogresspage/levelcompletionprogresspage.dart';

//此页面已经过AI美化过

// ── 数据模型 ──

class _ToolItem {
  final String title;
  final IconData icon;
  final WidgetBuilder pageBuilder;
  final Future<void> Function(BuildContext)? onTap;

  const _ToolItem({
    required this.title,
    required this.icon,
    required this.pageBuilder,
    this.onTap,
  });
}

class _ToolSection {
  final String title;
  final IconData icon;
  final List<_ToolItem> items;
  const _ToolSection({
    required this.title,
    required this.icon,
    required this.items,
  });
}

class _ToolCategory {
  final String title;
  final IconData icon;
  final IconData selectedIcon;
  const _ToolCategory({
    required this.title,
    required this.icon,
    required this.selectedIcon,
  });
}

/// 侧边栏分类，第一项为「全部」，其余按 [_ToolSection.title] 匹配
const List<_ToolCategory> _toolCategories = [
  _ToolCategory(
    title: '全部',
    icon: Icons.apps_outlined,
    selectedIcon: Icons.apps_rounded,
  ),
  _ToolCategory(
    title: '信息',
    icon: Icons.info_outline_rounded,
    selectedIcon: Icons.info_rounded,
  ),
  _ToolCategory(
    title: '工具',
    icon: Icons.handyman_outlined,
    selectedIcon: Icons.handyman_rounded,
  ),
  _ToolCategory(
    title: '其他',
    icon: Icons.widgets_outlined,
    selectedIcon: Icons.widgets_rounded,
  ),
];

// ── 主窗口 ──

class ToolPage extends StatefulWidget {
  const ToolPage({super.key});

  @override
  State<ToolPage> createState() => _ToolPageState();
}

class _ToolPageState extends State<ToolPage> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  int _categoryIndex = 0;

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  List<_ToolSection> get _sections => [
    _ToolSection(
      title: '工具',
      icon: Icons.handyman_outlined,
      items: [
        _ToolItem(
          title: '单曲Rating计算器',
          icon: Icons.calculate_outlined,
          pageBuilder: (_) => const RatingCalculator(),
        ),
        _ToolItem(
          title: '分数计算',
          icon: Icons.score_outlined,
          pageBuilder: (_) => ScoreCalculation(),
        ),
        _ToolItem(
          title: '各种B50生成',
          icon: Icons.image_outlined,
          pageBuilder: (_) => GenerateB50Page(),
        ),
        _ToolItem(
          title: '最新最热查歌',
          icon: Icons.search_outlined,
          pageBuilder: (_) => Searchsongzxzrpage(),
        ),
        _ToolItem(
          title: '随机歌曲',
          icon: Icons.casino_outlined,
          pageBuilder: (_) => const RandomMusicPage(),
        ),
        _ToolItem(
          title: '更新成绩',
          icon: Icons.sync,
          pageBuilder: (_) => Updatescorepage(),
        ),
        _ToolItem(
          title: '容错计算',
          icon: Icons.shield_outlined,
          pageBuilder: (_) => const FaulttoterantcomputationPage(totaltap: 0),
        ),
        _ToolItem(
          title: '吃分推荐',
          icon: Icons.recommend_outlined,
          pageBuilder: (_) => const SongRecommendationPage(),
        ),
        _ToolItem(
          title: '等级完成进度',
          icon: Icons.fact_check_outlined,
          pageBuilder: (_) => LevelCompletionProgressPage(),
        ),
        _ToolItem(
          title: 'Over Power计算',
          icon: Icons.rocket_launch_outlined,
          pageBuilder: (_) => const Overpowercalculationpage(),
        ),
        _ToolItem(
          title: '所有成绩查看',
          icon: Icons.view_list_outlined,
          pageBuilder: (_) => const Viewallgradespage(),
        ),
        _ToolItem(
          title: '友人对战',
          icon: Icons.sports_kabaddi_outlined,
          pageBuilder: (_) => const FriendBattlePage(),
        ),
        _ToolItem(
          title: '神秘转盘',
          icon: Icons.album_outlined,
          pageBuilder: (_) => const Chuqinturntablepage(),
        ),
        _ToolItem(
          title: '各种排行榜',
          icon: Icons.leaderboard_outlined,
          pageBuilder: (_) => const Variousrankingspage(),
        ),
        _ToolItem(
          title: 'OP进度',
          icon: Icons.leaderboard_outlined,
          pageBuilder: (_) => const Overpowerprogress(),
        ),
      ],
    ),
    _ToolSection(
      title: '信息',
      icon: Icons.info_outline_rounded,
      items: [
        _ToolItem(
          title: '段位认定',
          icon: Icons.functions_outlined,
          pageBuilder: (_) => Coursepage(),
        ),
        _ToolItem(
          title: '牌子进度',
          icon: Icons.emoji_events_outlined,
          pageBuilder: (_) => const Brandprogresspage(),
        ),
        _ToolItem(
          title: 'Nearcade搜索',
          icon: Icons.store,
          pageBuilder: (_) => Nearcademap(),
        ),
        _ToolItem(
          title: 'Rating趋势',
          icon: Icons.trending_up_outlined,
          pageBuilder: (_) => const SizedBox(),
          onTap: (ctx) async {
            try {
              final playerRatingTrendData =
                  SongDataStore.instance.playerRatingTrendData;
              final table = await returnSpot(data: playerRatingTrendData);
              if (!ctx.mounted) return;
              Navigator.push(
                ctx,
                MaterialPageRoute(
                  builder: (_) => RatingTrendPages(
                    playerRatingTrendData: playerRatingTrendData,
                    tableWidget: table,
                  ),
                ),
              );
            } catch (_) {
              if (!ctx.mounted) return;
              ScaffoldMessenger.of(ctx).showSnackBar(
                const SnackBar(content: Text('获取Rating趋势失败，请尝试在关于页面更新数据')),
              );
            }
          },
        ),
        _ToolItem(
          title: '玩家信息',
          icon: Icons.person_outlined,
          pageBuilder: (_) => const SizedBox(),
          onTap: (ctx) async {
            try {
              final playerdata = SongDataStore.instance.playerInfoData;
              if (playerdata.isEmpty) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(content: Text('获取玩家信息失败，请尝试在关于页面更新数据')),
                );
                return;
              }
              if (!ctx.mounted) return;
              Navigator.push(
                ctx,
                MaterialPageRoute(
                  builder: (_) => PlayerInfoPage(playerdata: playerdata),
                ),
              );
            } catch (_) {
              if (!ctx.mounted) return;
              ScaffoldMessenger.of(ctx).showSnackBar(
                const SnackBar(content: Text('获取玩家信息失败，请尝试在关于页面更新数据')),
              );
            }
          },
        ),

        _ToolItem(
          title: '收藏品查询',
          icon: Icons.inventory_2_outlined,
          pageBuilder: (_) => SearchCollectiblesPage(),
        ),
        _ToolItem(
          title: 'Linke Verse',
          icon: Icons.door_back_door_outlined,
          pageBuilder: (_) => const Linkedversepage(),
        ),

        _ToolItem(
          title: '更新日志',
          icon: Icons.newspaper,
          pageBuilder: (_) => const Chunithmnewspage(),
        ),
        _ToolItem(
          title: '等级划分与判定',
          icon: Icons.table_chart_outlined,
          pageBuilder: (_) => RankInfo(),
        ),
        _ToolItem(
          title: 'Rating颜色',
          icon: Icons.align_vertical_bottom_outlined,
          pageBuilder: (_) => RatingColor(),
        ),
        _ToolItem(
          title: '华立机厅搜索',
          icon: Icons.storefront,
          pageBuilder: (_) => SearchLobbyPage(),
        ),
        _ToolItem(
          title: 'Rating计算方式',
          icon: Icons.functions_outlined,
          pageBuilder: (_) => Ratingcalculationmethodpage(),
        ),
      ],
    ),
    _ToolSection(
      title: '其他',
      icon: Icons.widgets_outlined,
      items: [
        _ToolItem(
          title: '图片生成',
          icon: Icons.photo_outlined,
          pageBuilder: (_) => Generateimagesindexpage(),
        ),
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final String query = _query.trim().toLowerCase();
    final _ToolCategory category = _toolCategories[_categoryIndex];
    final List<_ToolSection> sections = _sections
        .where(
          (section) =>
              category.title == '全部' || section.title == category.title,
        )
        .map(
          (section) => _ToolSection(
            title: section.title,
            icon: section.icon,
            items: query.isEmpty
                ? section.items
                : section.items
                      .where((item) => item.title.toLowerCase().contains(query))
                      .toList(),
          ),
        )
        .where((section) => section.items.isNotEmpty)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          '工具',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        titleSpacing: 20,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeaderCard(cs),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildSidebar(cs),
                const SizedBox(width: 8),
                Expanded(child: _buildResultView(sections, cs)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebar(ColorScheme cs) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 0, 4),
      child: SizedBox(
        width: 88,
        child: Align(
          alignment: Alignment.topCenter,
          child: Container(
            key: const Key('toolsSidebar'),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              color: cs.surfaceContainerHigh.withAlpha(150),
              border: Border.all(
                color: cs.outlineVariant.withAlpha(40),
                width: 0.8,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < _toolCategories.length; i++) ...[
                  _buildSidebarTile(i, _toolCategories[i], cs),
                  if (i == 0)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
                      child: Container(
                        height: 0.8,
                        decoration: BoxDecoration(
                          color: cs.outlineVariant.withAlpha(50),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSidebarTile(int index, _ToolCategory item, ColorScheme cs) {
    final bool selected = _categoryIndex == index;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(15),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            if (selected) return;
            HapticFeedback.selectionClick();
            setState(() => _categoryIndex = index);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 2),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              color: selected
                  ? cs.primary.withAlpha(30)
                  : cs.surface.withAlpha(120),
              border: Border.all(
                color: selected
                    ? cs.primary.withAlpha(70)
                    : cs.outlineVariant.withAlpha(40),
                width: 0.8,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedScale(
                  scale: selected ? 1.06 : 1,
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  child: Icon(
                    selected ? item.selectedIcon : item.icon,
                    size: 20,
                    color: selected ? cs.primary : cs.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.1,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? cs.primary : cs.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildResultView(List<_ToolSection> sections, ColorScheme cs) {
    return Scrollbar(
      controller: _scrollController,
      child: SingleChildScrollView(
        controller: _scrollController,
        padding: const EdgeInsets.only(bottom: 110),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (sections.isEmpty)
              _buildEmptyState(cs)
            else
              for (final section in sections) _buildSection(section, cs),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderCard(ColorScheme cs) {
    final int totalTools = _sections.fold(
      0,
      (sum, section) => sum + section.items.length,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              cs.primaryContainer.withAlpha(165),
              cs.surfaceContainerHigh.withAlpha(205),
            ],
          ),
          border: Border.all(
            color: cs.outlineVariant.withAlpha(50),
            width: 0.8,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(20),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: cs.primary.withAlpha(38),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.handyman_rounded,
                      size: 22,
                      color: cs.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'TOOLBOX',
                          style: TextStyle(
                            fontSize: 10,
                            letterSpacing: 2,
                            fontWeight: FontWeight.w700,
                            color: cs.primary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$totalTools 个实用工具',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.2,
                            fontWeight: FontWeight.w600,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _searchController,
                textInputAction: TextInputAction.search,
                onChanged: (value) => setState(() => _query = value),
                style: const TextStyle(fontSize: 14),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: '搜索工具名称',
                  hintStyle: TextStyle(
                    fontSize: 14,
                    color: cs.onSurfaceVariant,
                  ),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    size: 20,
                    color: cs.onSurfaceVariant,
                  ),
                  prefixIconConstraints: const BoxConstraints(
                    minWidth: 42,
                    minHeight: 40,
                  ),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: '清空',
                          icon: Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: cs.onSurfaceVariant,
                          ),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                        ),
                  filled: true,
                  fillColor: cs.surface.withAlpha(160),
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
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
                    borderSide: BorderSide(
                      color: cs.primary.withAlpha(90),
                      width: 1.2,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSection(_ToolSection section, ColorScheme cs) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          color: cs.surfaceContainerHigh.withAlpha(150),
          border: Border.all(
            color: cs.outlineVariant.withAlpha(40),
            width: 0.8,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(section.icon, size: 18, color: cs.primary),
                const SizedBox(width: 8),
                Text(
                  section.title,
                  style: const TextStyle(
                    fontSize: 16,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 1.5,
                  ),
                  decoration: BoxDecoration(
                    color: cs.primary.withAlpha(30),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${section.items.length}',
                    style: TextStyle(
                      fontSize: 10.5,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                      color: cs.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                const double spacing = 10;
                final double itemWidth = (constraints.maxWidth - spacing) / 2;
                return Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: [
                    for (final item in section.items)
                      SizedBox(width: itemWidth, child: _buildTile(item, cs)),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTile(_ToolItem item, ColorScheme cs) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(15),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          if (item.onTap != null) {
            item.onTap!(context);
          } else {
            Navigator.push(
              context,
              MaterialPageRoute(builder: item.pageBuilder),
            );
          }
        },
        child: Ink(
          decoration: BoxDecoration(
            color: cs.surface.withAlpha(120),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: cs.outlineVariant.withAlpha(40),
              width: 0.8,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: cs.primary.withAlpha(28),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(item.icon, size: 18, color: cs.primary),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.25,
                      fontWeight: FontWeight.w600,
                      color: cs.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(ColorScheme cs) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 48, 12, 0),
      child: Column(
        children: [
          Icon(
            Icons.search_off_rounded,
            size: 44,
            color: cs.onSurfaceVariant.withAlpha(120),
          ),
          const SizedBox(height: 10),
          Text(
            '没有找到相关工具',
            style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
