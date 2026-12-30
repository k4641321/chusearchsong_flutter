import 'dart:developer';

import 'package:chusearchsong_flutter/function/commonfun.dart';
import 'package:chusearchsong_flutter/function/toolsfun/coursepagefun.dart';
import 'package:chusearchsong_flutter/function/writeandreadfun.dart';
import 'package:flutter/material.dart';

class Coursepage extends StatefulWidget {
  const Coursepage({super.key});

  @override
  State<Coursepage> createState() => _CoursepageState();
}

class _CoursepageState extends State<Coursepage> {
  List<CourseInfo> _courses = const [];
  List<String> _categories = const [];
  bool _loading = true;
  String? _error;

  Future<void> init() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final List<CourseInfo> courses = await loadCourseList();
      if (!mounted) return;
      setState(() {
        _courses = courses;
        _categories = returnCourseCategories(courses);
        _loading = false;
      });
    } catch (e, s) {
      log('$e\n$s');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = '$e';
      });
      if (_courses.isNotEmpty) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('读取缓存失败：$e')));
      }
    }
  }

  @override
  void initState() {
    super.initState();
    init();
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('段位认定'),
        centerTitle: false,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: CourseCircleIconButton(
              icon: Icons.refresh_rounded,
              tooltip: '重新读取缓存',
              onTap: _loading ? null : init,
            ),
          ),
        ],
      ),
      body: _buildBody(cs),
    );
  }

  Widget _buildBody(ColorScheme cs) {
    if (_courses.isEmpty) {
      if (_loading) return _buildLoading(cs);
      if (_error != null) return _buildError(cs);
    }
    if (_categories.isEmpty) return _buildEmpty(cs);

    return DefaultTabController(
      length: _categories.length,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 2, 4, 8),
            child: _buildTabBar(cs),
          ),
          Expanded(
            child: TabBarView(
              children: [
                for (final String category in _categories)
                  CourseCategoryView(
                    category: category,
                    courses: returnCoursesByCategory(_courses, category),
                    onRefresh: init,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar(ColorScheme cs) {
    return TabBar(
      isScrollable: true,
      tabAlignment: TabAlignment.start,
      dividerColor: Colors.transparent,
      indicatorSize: TabBarIndicatorSize.tab,
      indicator: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: cs.primary.withAlpha(30),
      ),
      splashBorderRadius: BorderRadius.circular(12),
      labelColor: cs.primary,
      unselectedLabelColor: cs.onSurfaceVariant,
      labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
      unselectedLabelStyle: const TextStyle(fontSize: 13),
      tabs: [
        for (final String category in _categories)
          Tab(height: 34, text: category),
      ],
    );
  }

  Widget _buildLoading(ColorScheme cs) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 26,
            height: 26,
            child: CircularProgressIndicator(strokeWidth: 2.4),
          ),
          const SizedBox(height: 14),
          Text(
            '正在读取段位缓存…',
            style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  Widget _buildError(ColorScheme cs) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.storage_rounded, size: 42, color: cs.error),
            const SizedBox(height: 12),
            Text(
              '读取段位缓存失败',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: cs.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _error ?? '',
              maxLines: 3,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: 14),
            FilledButton.tonalIcon(
              onPressed: init,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('重试'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty(ColorScheme cs) {
    return Center(
      child: Text(
        '暂无段位数据',
        style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
      ),
    );
  }
}

/// 单个段位等级的课题列表
class CourseCategoryView extends StatelessWidget {
  const CourseCategoryView({
    super.key,
    required this.category,
    required this.courses,
    required this.onRefresh,
  });

  final String category;
  final List<CourseInfo> courses;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(top: 4, bottom: 28),
            itemCount: courses.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) {
                return CourseSummaryBar(
                  category: category,
                  total: courses.length,
                  randomCount: returnCourseRandomCount(courses),
                );
              }
              final CourseInfo course = courses[index - 1];
              return CourseCard(
                course: course,
                songsData: SongDataStore.instance.songsData,
              );
            },
          ),
        ),
      ),
    );
  }
}

/// 等级概览条
class CourseSummaryBar extends StatelessWidget {
  const CourseSummaryBar({
    super.key,
    required this.category,
    required this.total,
    required this.randomCount,
  });

  final String category;
  final int total;
  final int randomCount;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final Color color = returnCourseCategoryColor(category);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
      child: Row(
        children: [
          Icon(Icons.military_tech_rounded, size: 18, color: color),
          const SizedBox(width: 6),
          Text(
            category,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '共 $total 个课题 · 随机 $randomCount 个',
              style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}

/// 段位课题卡片
class CourseCard extends StatelessWidget {
  const CourseCard({super.key, required this.course, required this.songsData});

  final CourseInfo course;
  final Map<String, dynamic> songsData;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final Color categoryColor = returnCourseCategoryColor(course.category);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 5, 16, 5),
      child: Container(
        decoration: BoxDecoration(
          color: cs.surfaceContainerLow,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: cs.outlineVariant.withAlpha(90)),
        ),
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    course.name.isEmpty ? '未命名课题' : course.name,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: cs.onSurface,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _CourseBadge(
                  text: course.isRandom ? '随机' : '固定',
                  color: course.isRandom ? categoryColor : cs.primary,
                ),
              ],
            ),
            const SizedBox(height: 10),
            _buildStats(cs),
            const SizedBox(height: 10),
            Divider(height: 1, color: cs.outlineVariant.withAlpha(90)),
            const SizedBox(height: 8),
            if (course.songs.isNotEmpty)
              ..._buildSongRows(cs, course.songs)
            else if (course.levelRanges.isNotEmpty)
              _buildLevelRanges(cs, categoryColor)
            else if (course.pools.isNotEmpty)
              ..._buildPools(context, cs, categoryColor)
            else
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  '该课题暂无曲目数据',
                  style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStats(ColorScheme cs) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        _CourseStatChip(
          icon: Icons.favorite_rounded,
          label: 'LIFE',
          value: '${course.life}',
          color: Colors.pinkAccent,
        ),
        _CourseStatChip(
          icon: Icons.healing_rounded,
          label: '回复',
          value: '${course.recover}',
          color: Colors.teal,
        ),
        for (final String key in const [
          'justice_critical',
          'justice',
          'attack',
          'miss',
        ])
          if (course.damage.containsKey(key))
            _CourseStatChip(
              label: returnCourseDamageShortName(key),
              value: '${course.damage[key]}',
              color: returnCourseDamageColor(course.damage[key] ?? 0),
            ),
      ],
    );
  }

  List<Widget> _buildSongRows(ColorScheme cs, List<CourseSong> songs) {
    return [
      for (final CourseSong song in songs)
        CourseSongTile(song: song, songsData: songsData),
    ];
  }

  Widget _buildLevelRanges(ColorScheme cs, Color categoryColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.shuffle_rounded, size: 14, color: cs.onSurfaceVariant),
            const SizedBox(width: 5),
            Text(
              '从以下定数区间随机抽取',
              style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
            ),
          ],
        ),
        const SizedBox(height: 8),
        for (int i = 0; i < course.levelRanges.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                _CourseBadge(text: '${i + 1}', color: categoryColor),
                const SizedBox(width: 8),
                Text(
                  returnCourseLevelRangeText(course.levelRanges[i]),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: cs.onSurface,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  List<Widget> _buildPools(
    BuildContext context,
    ColorScheme cs,
    Color categoryColor,
  ) {
    return [
      Row(
        children: [
          Icon(Icons.shuffle_rounded, size: 14, color: cs.onSurfaceVariant),
          const SizedBox(width: 5),
          Text(
            '共 ${course.pools.length} 个曲池随机抽取',
            style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
          ),
        ],
      ),
      const SizedBox(height: 4),
      for (int i = 0; i < course.pools.length; i++)
        Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            tilePadding: EdgeInsets.zero,
            dense: true,
            shape: const Border(),
            collapsedShape: const Border(),
            childrenPadding: const EdgeInsets.only(left: 6),
            leading: _CourseBadge(text: '曲池 ${i + 1}', color: categoryColor),
            title: Text(
              '${course.pools[i].length} 首曲目',
              style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
            ),
            children: _buildSongRows(cs, course.pools[i]),
          ),
        ),
    ];
  }
}

/// 课题中的单曲条目
class CourseSongTile extends StatelessWidget {
  const CourseSongTile({
    super.key,
    required this.song,
    required this.songsData,
  });

  final CourseSong song;
  final Map<String, dynamic> songsData;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final Color diffColor = returnCourseDifficultyColor(song.difficulty);
    final double level = returnCourseSongLevel(
      songId: song.id,
      difficulty: song.difficulty,
      songsData: songsData,
    );
    final String title = song.title.isEmpty ? '未知曲目' : song.title;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: buildImageWidget(
              url: returnCourseJacketUrl(song.id),
              width: 44,
              height: 44,
              fit: BoxFit.cover,
              placeholder: Container(
                width: 44,
                height: 44,
                color: cs.surfaceContainerHighest,
              ),
              errorWidget: Container(
                width: 44,
                height: 44,
                color: cs.surfaceContainerHighest,
                child: Icon(
                  Icons.music_note_rounded,
                  size: 18,
                  color: cs.onSurfaceVariant,
                ),
              ),
            ),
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
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: cs.onSurface,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  level >= 0
                      ? '${returnCourseDifficultyName(song.difficulty)} ${level == level.roundToDouble() ? level.round() : level}'
                      : returnCourseDifficultyName(song.difficulty),
                  style: TextStyle(fontSize: 11, color: diffColor),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _CourseBadge(
            text: returnCourseDifficultyName(song.difficulty),
            color: diffColor,
          ),
        ],
      ),
    );
  }
}

/// 小徽标
class _CourseBadge extends StatelessWidget {
  const _CourseBadge({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withAlpha(28),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

/// 课题属性胶囊
class _CourseStatChip extends StatelessWidget {
  const _CourseStatChip({
    required this.label,
    required this.value,
    required this.color,
    this.icon,
  });

  final String label;
  final String value;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withAlpha(22),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

/// 圆形图标按钮
class CourseCircleIconButton extends StatelessWidget {
  const CourseCircleIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: Opacity(
        opacity: onTap == null ? 0.45 : 1,
        child: Material(
          color: cs.primary.withAlpha(22),
          borderRadius: BorderRadius.circular(12),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(9),
              child: Icon(icon, size: 20, color: cs.primary),
            ),
          ),
        ),
      ),
    );
  }
}
