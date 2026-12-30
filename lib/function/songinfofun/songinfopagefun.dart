import 'dart:convert';
import 'dart:developer';

import 'package:chusearchsong_flutter/function/toolsfun/searchcollectiblespagefun.dart';
import 'package:chusearchsong_flutter/function/writeandreadfun.dart';
import 'package:chusearchsong_flutter/pages/songinfopages/songratepage.dart';
import 'package:chusearchsong_flutter/pages/toolspages/tools/ratingcalculatorpage.dart';
import 'package:flutter/material.dart';
import 'package:marquee/marquee.dart';

import '../../pages/songinfopages/chartviewpage.dart';
import '../../pages/songinfopages/rankinglistpage.dart';
import '../../pages/songinfopages/scorehistorypage.dart';
import '../../pages/toolspages/tools/faulttoterantcomputationpage.dart';
import '../commonfun.dart';
import '../request.dart';

// ---------------------------------------------------------------------------
// 设计层：颜色、圆角与基础组件
// ---------------------------------------------------------------------------

/// 卡片统一圆角。
const double songInfoRadius = 20;

/// 各难度的强调色，浅色与深色主题下都保持可读。
Color songInfoDifficultyColor(int? difficulty) {
  switch (difficulty) {
    case 0:
      return const Color(0xFF43A047);
    case 1:
      return const Color(0xFFFB8C00);
    case 2:
      return const Color(0xFFE53935);
    case 3:
      return const Color(0xFFAB47BC);
    case 4:
      return const Color.fromARGB(255, 104, 104, 104);
    case 5:
      return const Color(0xFFEC407A);
    default:
      return const Color(0xFF78909C);
  }
}

/// 难度的短标签。
String songInfoDifficultyLabel(int? difficulty) {
  switch (difficulty) {
    case 0:
      return 'BASIC';
    case 1:
      return 'ADVANCED';
    case 2:
      return 'EXPERT';
    case 3:
      return 'MASTER';
    case 4:
      return 'ULTIMA';
    case 5:
      return "WORLD'S END";
    default:
      return 'UNKNOWN';
  }
}

/// 分区卡片：统一圆角、细描边、柔和投影与可选染色。
Widget songInfoSectionCard(
  BuildContext context, {
  required Widget child,
  Color? tint,
  EdgeInsetsGeometry margin = const EdgeInsets.fromLTRB(12, 6, 12, 6),
  EdgeInsetsGeometry padding = const EdgeInsets.fromLTRB(14, 13, 14, 14),
}) {
  final ColorScheme cs = Theme.of(context).colorScheme;
  final Color base = cs.surfaceContainerLow;
  final Color surface = tint == null
      ? base
      : Color.alphaBlend(tint.withValues(alpha: 0.14), base);
  return Padding(
    padding: margin,
    child: Container(
      padding: padding,
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(songInfoRadius),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.45)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    ),
  );
}

/// 分区标题：图标胶囊 + 标题 + 可选尾部内容。
Widget songInfoSectionHeader(
  BuildContext context, {
  required IconData icon,
  required String title,
  Widget? trailing,
  EdgeInsetsGeometry padding = const EdgeInsets.only(bottom: 10),
}) {
  final ColorScheme cs = Theme.of(context).colorScheme;
  return Padding(
    padding: padding,
    child: Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: cs.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 16, color: cs.primary),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
              color: cs.onSurface,
            ),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

/// 键值行：图标 + 标签 + 值，长按可复制。
Widget songInfoInfoRow(
  BuildContext context, {
  required IconData icon,
  required String label,
  required String value,
  VoidCallback? onLongPress,
  double labelWidth = 92,
}) {
  final ColorScheme cs = Theme.of(context).colorScheme;
  return InkWell(
    onLongPress: onLongPress,
    borderRadius: BorderRadius.circular(10),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, size: 16, color: cs.primary),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: labelWidth,
            child: Text(
              label,
              style: TextStyle(fontSize: 13.5, color: cs.onSurfaceVariant),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: cs.onSurface,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// 大号数字展示块，用于 Score 与定数。
Widget songInfoStatBlock(
  BuildContext context, {
  required String label,
  required String value,
  Color? accent,
  double fontSize = 40,
}) {
  final ColorScheme cs = Theme.of(context).colorScheme;
  final Color color = accent ?? cs.primary;
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(vertical: 12),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.09),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: color.withValues(alpha: 0.18)),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.2,
            color: cs.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w800,
            height: 1.05,
            color: color,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    ),
  );
}

/// 空状态提示。
Widget songInfoEmptyHint(BuildContext context, String text) {
  final ColorScheme cs = Theme.of(context).colorScheme;
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.inbox_outlined, size: 15, color: cs.onSurfaceVariant),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
          ),
        ),
      ],
    ),
  );
}

/// 加载中提示。
Widget songInfoLoadingHint(BuildContext context, String text) {
  final ColorScheme cs = Theme.of(context).colorScheme;
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 6),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(
          width: 13,
          height: 13,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: cs.primary.withValues(alpha: 0.7),
          ),
        ),
        const SizedBox(width: 9),
        Flexible(
          child: Text(
            text,
            style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
          ),
        ),
      ],
    ),
  );
}

/// 单个别名/收藏品胶囊。
Widget songInfoPill(
  BuildContext context, {
  required String text,
  Color? color,
  VoidCallback? onLongPress,
}) {
  final ColorScheme cs = Theme.of(context).colorScheme;
  final Color accent = color ?? cs.primary;
  return InkWell(
    onLongPress: onLongPress,
    borderRadius: BorderRadius.circular(20),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: cs.onSurface,
        ),
      ),
    ),
  );
}

/// 标签分区：标题 + 居中排列的胶囊。
Widget songInfoTagSection(
  BuildContext context, {
  required IconData icon,
  required String title,
  required List<Widget> children,
}) {
  return songInfoSectionCard(
    context,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        songInfoSectionHeader(context, icon: icon, title: title),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: children,
        ),
      ],
    ),
  );
}

/// 一个「图标 + 标签 + 值」的小指标。
class SongInfoMetric {
  final IconData icon;
  final String label;
  final String value;

  const SongInfoMetric(this.icon, this.label, this.value);
}

Widget _metricTile(BuildContext context, SongInfoMetric metric) {
  final ColorScheme cs = Theme.of(context).colorScheme;
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
    decoration: BoxDecoration(
      color: cs.surfaceContainerHighest.withValues(alpha: 0.55),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(metric.icon, size: 13, color: cs.primary),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                metric.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Text(
          metric.value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: cs.onSurface,
          ),
        ),
      ],
    ),
  );
}

/// 两列排列的指标网格。
Widget songInfoMetricGrid(BuildContext context, List<SongInfoMetric> metrics) {
  final List<Widget> rows = [];
  for (var i = 0; i < metrics.length; i += 2) {
    rows.add(
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            Expanded(child: _metricTile(context, metrics[i])),
            const SizedBox(width: 8),
            Expanded(
              child: i + 1 < metrics.length
                  ? _metricTile(context, metrics[i + 1])
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
  return Column(mainAxisSize: MainAxisSize.min, children: rows);
}

/// 一个操作项。
class SongInfoAction {
  final IconData icon;
  final String label;
  final bool primary;

  const SongInfoAction({
    required this.icon,
    required this.label,
    this.primary = false,
  });
}

/// 图标在上、文字在下的操作磁贴行。
Widget songInfoActionBar(
  BuildContext context,
  List<SongInfoAction> actions,
  void Function(int index) onTap,
) {
  final ColorScheme cs = Theme.of(context).colorScheme;
  final List<Widget> tiles = [];
  for (var i = 0; i < actions.length; i++) {
    final SongInfoAction action = actions[i];
    void handler() => onTap(i);
    if (i > 0) tiles.add(const SizedBox(width: 10));
    tiles.add(
      Expanded(
        child: InkWell(
          onTap: handler,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            decoration: BoxDecoration(
              color: action.primary
                  ? cs.primary.withValues(alpha: 0.12)
                  : cs.surfaceContainerLow,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: action.primary
                    ? cs.primary.withValues(alpha: 0.35)
                    : cs.outlineVariant.withValues(alpha: 0.45),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  action.icon,
                  size: 20,
                  color: action.primary ? cs.primary : cs.onSurfaceVariant,
                ),
                const SizedBox(height: 6),
                Text(
                  action.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: action.primary ? cs.primary : cs.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
  return Padding(
    padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
    child: Row(children: tiles),
  );
}

/// 等宽排列的按钮行。
Widget songInfoButtonRow(
  BuildContext context,
  List<SongInfoAction> actions,
  void Function(int index) onTap,
) {
  final List<Widget> children = [];
  for (var i = 0; i < actions.length; i++) {
    final SongInfoAction action = actions[i];
    void handler() => onTap(i);
    final ButtonStyle style = ButtonStyle(
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(vertical: 11, horizontal: 8),
      ),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      textStyle: const WidgetStatePropertyAll(
        TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
    );
    if (i > 0) children.add(const SizedBox(width: 8));
    children.add(
      Expanded(
        child: action.primary
            ? FilledButton.tonalIcon(
                onPressed: handler,
                style: style,
                icon: Icon(action.icon, size: 17),
                label: Text(action.label, maxLines: 1),
              )
            : OutlinedButton.icon(
                onPressed: handler,
                style: style,
                icon: Icon(action.icon, size: 17),
                label: Text(action.label, maxLines: 1),
              ),
      ),
    );
  }
  return Padding(
    padding: const EdgeInsets.fromLTRB(12, 4, 12, 2),
    child: Row(children: children),
  );
}

class _NoteSegment {
  final String label;
  final int count;
  final Color color;

  const _NoteSegment(this.label, this.count, this.color);
}

List<_NoteSegment> _noteSegments(Map notes, Color accent) {
  int read(String key) {
    final dynamic value = notes[key];
    return value is num ? value.toInt() : 0;
  }

  return [
    _NoteSegment('TAP', read('tap'), accent),
    _NoteSegment('HOLD', read('hold'), const Color(0xFF26A69A)),
    _NoteSegment('SLIDE', read('slide'), const Color(0xFF7E57C2)),
    _NoteSegment('AIR', read('air'), const Color(0xFF42A5F5)),
    _NoteSegment('FLICK', read('flick'), const Color(0xFFEC407A)),
  ];
}

/// 物量构成：总物量 + 比例条 + 图例。
Widget songInfoNoteBar(
  BuildContext context, {
  required Object? notes,
  required Color accent,
}) {
  final ColorScheme cs = Theme.of(context).colorScheme;
  if (notes is! Map) {
    return songInfoEmptyHint(context, '暂无物量数据');
  }
  final List<_NoteSegment> segments = _noteSegments(
    notes,
    accent,
  ).where((segment) => segment.count > 0).toList();
  final int sum = segments.fold(0, (value, segment) => value + segment.count);
  if (sum <= 0) {
    return songInfoEmptyHint(context, '暂无物量数据');
  }
  final dynamic rawTotal = notes['total'];
  final String total = rawTotal is num ? '${rawTotal.toInt()}' : '$sum';

  return Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Icon(Icons.analytics_outlined, size: 14, color: cs.onSurfaceVariant),
          const SizedBox(width: 5),
          Text(
            '物量构成',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: cs.onSurfaceVariant,
            ),
          ),
          const Spacer(),
          Text(
            total,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: cs.onSurface,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
      const SizedBox(height: 8),
      ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: SizedBox(
          height: 10,
          child: Row(
            children: [
              for (final segment in segments)
                Expanded(
                  flex: segment.count,
                  child: ColoredBox(color: segment.color),
                ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 10,
        runSpacing: 6,
        children: [
          for (final segment in segments)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: segment.color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  '${segment.label} ${segment.count}',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: cs.onSurfaceVariant,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
        ],
      ),
    ],
  );
}

// ---------------------------------------------------------------------------
// 数据层：成绩、谱面、其余信息、别名、关联收藏品
// ---------------------------------------------------------------------------

Widget _rankBadge(BuildContext context, String rank) {
  final ColorScheme cs = Theme.of(context).colorScheme;
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
    decoration: BoxDecoration(
      color: cs.primary,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      rank,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.6,
        color: cs.onPrimary,
      ),
    ),
  );
}

Widget _levelBadge(BuildContext context, Color accent, String level) {
  if (level.isEmpty) return const SizedBox.shrink();
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
    decoration: BoxDecoration(
      color: accent.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: accent.withValues(alpha: 0.5)),
    ),
    child: Text(
      level,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w800,
        color: accent,
      ),
    ),
  );
}

/// 最佳成绩卡片，长按进入成绩历史。
Widget _scoreCard(
  BuildContext context, {
  required Map entry,
  required int songid,
  required int diffindex,
  required Color tint,
}) {
  final ColorScheme cs = Theme.of(context).colorScheme;
  final String rank = '${entry['rank']}'.replaceFirst('p', '+').toUpperCase();
  return InkWell(
    onLongPress: () => Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) =>
            ScoreHistoryPage(songid: songid, diffindex: diffindex),
      ),
    ),
    borderRadius: BorderRadius.circular(songInfoRadius),
    child: songInfoSectionCard(
      context,
      tint: tint,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          songInfoSectionHeader(
            context,
            icon: Icons.emoji_events_outlined,
            title: '最佳成绩',
            trailing: _rankBadge(context, rank),
          ),
          songInfoStatBlock(
            context,
            label: 'SCORE',
            value: '${entry['score']}',
          ),
          const SizedBox(height: 12),
          songInfoMetricGrid(context, [
            SongInfoMetric(Icons.trending_up, 'Rating', '${entry['rating']}'),
            SongInfoMetric(Icons.bolt, 'Over Power', '${entry['over_power']}'),
            SongInfoMetric(
              Icons.check_circle_outline,
              'Clear',
              '${entry['clear']}',
            ),
            SongInfoMetric(
              Icons.auto_awesome,
              'Full Combo',
              '${entry['full_combo']}',
            ),
            SongInfoMetric(Icons.link, 'Full Chain', '${entry['full_chain']}'),
          ]),
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              '长按查看成绩历史',
              style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
            ),
          ),
        ],
      ),
    ),
  );
}

Future<Widget> returnscore({
  required int song,
  required int i,
  required Color corlor,
  required BuildContext context,
}) async {
  try {
    final List allscore = SongDataStore.instance.playerAllScore;
    Map? matched;
    for (final entry in allscore) {
      if (entry is! Map) continue;
      if (entry['id'] != song) continue;
      if (entry['level_index'] != i) continue;
      matched = entry;
    }
    if (matched == null) return songInfoEmptyHint(context, '暂无该难度的成绩');
    if (!context.mounted) return songInfoEmptyHint(context, '暂无该难度的成绩');
    return _scoreCard(
      context,
      entry: matched,
      songid: song,
      diffindex: i,
      tint: corlor,
    );
  } catch (e) {
    log('$e', name: 'songinfopagefun.dart', level: 1000);
    return songInfoEmptyHint(context, '成绩解析失败');
  }
}

Widget _noteDesignerRow(BuildContext context, dynamic diff) {
  final ColorScheme cs = Theme.of(context).colorScheme;
  final String designer = '${diff is Map ? diff['note_designer'] : ''}';
  return Align(
    alignment: Alignment.centerLeft,
    child: InkWell(
      onLongPress: () => copytext(text: designer, context: context),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Text.rich(
          TextSpan(
            text: '谱师  ',
            style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
            children: [
              TextSpan(
                text: designer,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: cs.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Widget _difficultyPanel(
  BuildContext context, {
  required Map<String, dynamic> song,
  required dynamic diff,
  required int index,
  required int difficulty,
  required Color color,
  required Widget score,
  String? error,
}) {
  final Color diffColor = songInfoDifficultyColor(difficulty);
  final dynamic levelValue = diff is Map ? diff['level_value'] : null;
  final String level = diff is Map ? '${diff['level'] ?? ''}' : '';
  final bool hasChart = error == null;

  final List<Widget> blocks = [];

  if (hasChart) {
    blocks.add(
      InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) =>
                ChartViewPage(songid: song['id'], diffindex: difficulty),
          ),
        ),
        onLongPress: () {
          final dynamic notes = diff is Map ? diff['notes'] : null;
          final dynamic totaltap = notes is Map ? notes['total'] : null;
          if (totaltap is! num) return;
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) =>
                  FaulttoterantcomputationPage(totaltap: totaltap.toInt()),
            ),
          );
        },
        borderRadius: BorderRadius.circular(songInfoRadius),
        child: songInfoSectionCard(
          context,
          tint: color,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              songInfoSectionHeader(
                context,
                icon: Icons.queue_music,
                title: '谱面信息',
                trailing: _levelBadge(context, diffColor, level),
              ),
              _noteDesignerRow(context, diff),
              const SizedBox(height: 10),
              InkWell(
                onTap: levelValue is num
                    ? () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) =>
                              RatingCalculator(count: levelValue.toDouble()),
                        ),
                      )
                    : null,
                borderRadius: BorderRadius.circular(16),
                child: songInfoStatBlock(
                  context,
                  label: '定数 · 点击计算 Rating',
                  value: levelValue is num ? '$levelValue' : '--',
                  accent: diffColor,
                ),
              ),
              const SizedBox(height: 12),
              songInfoNoteBar(
                context,
                notes: diff is Map ? diff['notes'] : null,
                accent: diffColor,
              ),
            ],
          ),
        ),
      ),
    );
  } else {
    blocks.add(
      songInfoSectionCard(
        context,
        tint: color,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            songInfoSectionHeader(
              context,
              icon: Icons.error_outline,
              title: '谱面信息获取失败',
            ),
            songInfoEmptyHint(context, error),
          ],
        ),
      ),
    );
  }

  blocks.add(score);
  blocks.add(
    songInfoButtonRow(
      context,
      [
        const SongInfoAction(
          icon: Icons.leaderboard_outlined,
          label: '排行榜',
          primary: true,
        ),
        // hasChart
        //     ? const SongInfoAction(icon: Icons.timeline, label: '历史定数')
        //     : const SongInfoAction(
        //         icon: Icons.local_fire_department,
        //         label: '鸟率',
        //       ),
      ],
      (i) {
        if (i == 0) {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) =>
                  RankingListPage(songid: song['id'], levelindex: index),
            ),
          );
          return;
        }
        if (hasChart) {
          showDialog(
            context: context,
            builder: (context) => HistoricalConstDialog(
              songid: song['id'],
              diffindex: difficulty,
              currentLevel: level,
              currentValue: levelValue is num ? levelValue : null,
            ),
          );
        } else {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) =>
                  Songratepage(songid: song['id'], index: index),
            ),
          );
        }
      },
    ),
  );

  return Column(mainAxisSize: MainAxisSize.min, children: blocks);
}

/// 为每个难度生成一整块内容（谱面信息 + 成绩 + 操作）。
Future<List<Widget>> returnDiffTabBarView({
  required Map<String, dynamic> songbasedata,
  required Color color,
  required BuildContext context,
}) async {
  final List<Widget> panels = [];
  try {
    final Map<String, dynamic> songInfo = songbasedata;
    // await requestSongInfo(
    //   id: songbasedata['id'],
    // );
    final dynamic rawDiffs = songInfo['difficulties'];
    final List diffs = rawDiffs is List ? rawDiffs : const [];
    for (var i = 0; i < diffs.length; i++) {
      if (!context.mounted) return panels;
      final dynamic diff = diffs[i];
      final int difficulty = diff is Map && diff['difficulty'] is num
          ? (diff['difficulty'] as num).toInt()
          : -1;
      final Widget score = await returnscore(
        song: songbasedata['id'],
        i: i,
        corlor: color,
        context: context,
      );
      if (!context.mounted) return panels;
      panels.add(
        _difficultyPanel(
          context,
          song: songbasedata,
          diff: diff,
          index: i,
          difficulty: difficulty,
          color: color,
          score: score,
        ),
      );
    }
    return panels;
  } catch (e, stack) {
    log('$e\n$stack', name: 'songinfopagefun.dart', level: 1000);
    final dynamic rawDiffs = songbasedata['difficulties'];
    final List diffs = rawDiffs is List ? rawDiffs : const [];
    for (var i = 0; i < diffs.length; i++) {
      if (!context.mounted) return panels;
      final dynamic diff = diffs[i];
      final int difficulty = diff is Map && diff['difficulty'] is num
          ? (diff['difficulty'] as num).toInt()
          : -1;
      final Widget score = await returnscore(
        song: songbasedata['id'],
        i: i,
        corlor: color,
        context: context,
      );
      if (!context.mounted) return panels;
      panels.add(
        _difficultyPanel(
          context,
          song: songbasedata,
          diff: diff,
          index: i,
          difficulty: difficulty,
          color: color,
          score: score,
          error: '$e',
        ),
      );
    }
    return panels;
  }
}

/// 曲目资料的键值行（不含标题，由页面统一组织）。
Future<List<Widget>> returnSongInformation({
  required Map<String, dynamic> songbasedata,
  required BuildContext context,
}) async {
  final List<Widget> rows = [];
  try {
    final Map<String, dynamic> songInfo = songbasedata;
    // await requestSongInfo(id: songid);
    if (!context.mounted) return rows;
    if (songInfo.isEmpty) {
      return [songInfoEmptyHint(context, '获取其余信息失败')];
    }

    if (songInfo['map'] != null) {
      final String map = '${songInfo['map']}';
      rows.add(
        songInfoInfoRow(
          context,
          icon: Icons.map_outlined,
          label: '所属地图',
          value: map,
          onLongPress: () => copytext(text: map, context: context),
        ),
      );
    }
    if (songInfo['locked'] != null) {
      final bool locked = songInfo['locked'] == true;
      rows.add(
        songInfoInfoRow(
          context,
          icon: locked ? Icons.lock_outline : Icons.lock_open_outlined,
          label: '需要解锁',
          value: locked ? '是' : '否',
        ),
      );
    }
    if (songInfo['rights'] != null) {
      final String rights = '${songInfo['rights']}';
      rows.add(
        songInfoInfoRow(
          context,
          icon: Icons.copyright_outlined,
          label: '版权',
          value: rights,
          onLongPress: () => copytext(text: rights, context: context),
        ),
      );
    }
    if (songInfo['disabled'] != null) {
      final bool disabled = songInfo['disabled'];
      rows.add(
        songInfoInfoRow(
          context,
          icon: Icons.delete_outline,
          label: '是否删除',
          value: disabled ? '是' : '否',
        ),
      );
    }
    if (rows.isEmpty) {
      return [songInfoEmptyHint(context, '暂无其余信息')];
    }
    return rows;
  } catch (e, stack) {
    log('$e\n$stack', name: 'songinfopagefun.dart', level: 1000);
    return [songInfoEmptyHint(context, '其余信息请求失败')];
  }
}

/// 别名胶囊列表。
Future<List<Widget>> returnAlias({
  required int id,
  required BuildContext context,
  required Color color,
}) async {
  final List<Widget> result = [];
  try {
    final Map<String, dynamic> aliasjson = SongDataStore.instance.aliasData;
    final List alias = aliasjson['aliases'] ?? [];
    for (var i in alias) {
      if (i['song_id'] != id) continue;
      for (var j in (i['aliases'] ?? [])) {
        result.add(
          songInfoPill(
            context,
            text: '$j',
            color: color,
            onLongPress: () => copytext(text: '$j', context: context),
          ),
        );
      }
    }
    if (result.isEmpty) {
      return [songInfoEmptyHint(context, '暂无别名')];
    }
  } catch (e) {
    log('$e', name: 'songinfopagefun.dart', level: 1000);
    return [songInfoEmptyHint(context, '获取别名失败')];
  }
  return result;
}

/// 关联收藏品部件。
Future<List<Widget>> returnRelatedCollectibles({
  required int id,
  required BuildContext context,
}) async {
  final List<Widget> result = [];
  final Widget emptyHint = songInfoEmptyHint(context, '暂无关联收藏品');
  try {
    final String requestresultstr = await requestRelatedCollectibles(id: id);
    final List requestresult = json.decode(requestresultstr);
    if (requestresult.isEmpty) return [emptyHint];
    for (var i in requestresult) {
      if (!context.mounted) return result.isEmpty ? [emptyHint] : result;
      final List<Widget> result2 = await searchCollectibles(
        searchtext: i['id'].toString(),
        context: context,
        searchtype: i['type'],
        isSonginfo: true,
      );
      result.addAll(result2);
    }
  } catch (e) {
    log('$e', name: 'songinfopagefun.dart', level: 1000);
    if (!context.mounted) return [emptyHint];
    return [songInfoEmptyHint(context, '获取关联收藏品失败')];
  }
  if (result.isEmpty) return [emptyHint];
  return result;
}

/// 难度选择 + 对应成绩区块。
Future<Widget> returnChartInfoAndSocre({
  required Map<String, dynamic> songbasedata,
  required Color color,
  required BuildContext context,
}) async {
  final List<Widget> panels = await returnDiffTabBarView(
    songbasedata: songbasedata,
    color: color,
    context: context,
  );
  if (!context.mounted) return const SizedBox.shrink();
  final dynamic rawDiffs = songbasedata['difficulties'];
  final List difficulties = rawDiffs is List ? rawDiffs : const [];
  return SongInfoChartSection(
    difficulties: difficulties,
    panels: panels,
    initialIndex: difficulties.length > 3 ? 3 : 0,
  );
}

/// 难度切换 + 当前难度内容，直接内嵌在外层滚动里，避免嵌套滚动。
class SongInfoChartSection extends StatefulWidget {
  final List<dynamic> difficulties;
  final List<Widget> panels;
  final int initialIndex;

  const SongInfoChartSection({
    super.key,
    required this.difficulties,
    required this.panels,
    required this.initialIndex,
  });

  @override
  State<SongInfoChartSection> createState() => _SongInfoChartSectionState();
}

class _SongInfoChartSectionState extends State<SongInfoChartSection> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
  }

  @override
  void didUpdateWidget(covariant SongInfoChartSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    final int count = widget.panels.length;
    if (count == 0) {
      _index = 0;
    } else if (_index >= count) {
      _index = count - 1;
    }
  }

  Widget _chip(BuildContext context, int position, int selected) {
    final dynamic raw = widget.difficulties[position];
    final int difficulty = raw is Map && raw['difficulty'] is num
        ? (raw['difficulty'] as num).toInt()
        : -1;
    final String level = raw is Map ? '${raw['level'] ?? ''}' : '';
    final Color accent = songInfoDifficultyColor(difficulty);
    final bool isSelected = position == selected;

    return InkWell(
      onTap: () => setState(() => _index = position),
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? accent : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? accent : accent.withValues(alpha: 0.45),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              songInfoDifficultyLabel(difficulty),
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.4,
                color: isSelected ? Colors.white : accent,
              ),
            ),
            if (level.isNotEmpty) ...[
              const SizedBox(width: 6),
              Text(
                level,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: isSelected
                      ? Colors.white.withValues(alpha: 0.9)
                      : accent.withValues(alpha: 0.8),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final int count = widget.panels.length;
    if (count == 0) {
      return songInfoSectionCard(
        context,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            songInfoSectionHeader(
              context,
              icon: Icons.grid_view_rounded,
              title: '难度与成绩',
            ),
            songInfoEmptyHint(context, '暂无谱面数据'),
          ],
        ),
      );
    }
    final int selected = _index < 0
        ? 0
        : (_index >= count ? count - 1 : _index);
    final int chipCount = widget.difficulties.length < count
        ? widget.difficulties.length
        : count;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        songInfoSectionCard(
          context,
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              songInfoSectionHeader(
                context,
                icon: Icons.grid_view_rounded,
                title: '难度与成绩',
                trailing: Text(
                  '${selected + 1} / $count',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (var i = 0; i < chipCount; i++)
                      Padding(
                        padding: EdgeInsets.only(
                          right: i == chipCount - 1 ? 0 : 8,
                        ),
                        child: _chip(context, i, selected),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        widget.panels[selected],
      ],
    );
  }
}

/// 顶栏标题：内容溢出时自动滚动。
Widget autoMarqueeText(String text) {
  return LayoutBuilder(
    builder: (context, constraints) {
      final ColorScheme cs = Theme.of(context).colorScheme;
      final TextStyle titleStyle = TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w700,
        color: cs.onSurface,
      );

      final TextPainter painter = TextPainter(
        text: TextSpan(text: text, style: titleStyle),
        maxLines: 1,
        textDirection: TextDirection.ltr,
      )..layout();
      final bool isOverflow = painter.width > constraints.maxWidth;

      return SizedBox(
        height: kToolbarHeight,
        child: isOverflow
            ? Marquee(
                text: text,
                style: titleStyle,
                velocity: 40,
                blankSpace: 50,
                pauseAfterRound: const Duration(seconds: 1),
              )
            : Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  text,
                  style: titleStyle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
      );
    },
  );
}

/// 展示同一难度在过去各历史版本中的定数变化。
class HistoricalConstDialog extends StatefulWidget {
  final int songid;
  final int diffindex;
  final String currentLevel;
  final num? currentValue;

  const HistoricalConstDialog({
    super.key,
    required this.songid,
    required this.diffindex,
    required this.currentLevel,
    this.currentValue,
  });

  @override
  State<HistoricalConstDialog> createState() => _HistoricalConstDialogState();
}

class _HistoricalConstDialogState extends State<HistoricalConstDialog> {
  final Map<String, Map<String, dynamic>?> _versionData = {};
  final Set<String> _failedVersions = {};
  List<String> _versionNames = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final versions = SongDataStore.instance.historicalVersion;
    _versionNames = versions.keys.cast<String>().toList();
    final results = await Future.wait(
      _versionNames.map((name) => _fetchVersion(name, versions[name] as int)),
    );
    if (!mounted) return;
    setState(() {
      for (var i = 0; i < _versionNames.length; i++) {
        _versionData[_versionNames[i]] = results[i];
      }
      _loading = false;
    });
  }

  /// 返回该版本的谱面数据；未收录时返回 null，请求失败时记入 [_failedVersions]。
  Future<Map<String, dynamic>?> _fetchVersion(String name, int version) async {
    try {
      final info = await requestSongInfo(id: widget.songid, version: version);
      final diffs = info['difficulties'];
      if (diffs is! List) return null;
      for (final diff in diffs) {
        if (diff is Map && diff['difficulty'] == widget.diffindex) {
          return Map<String, dynamic>.from(diff);
        }
      }
      return null;
    } catch (e) {
      _failedVersions.add(name);
      return null;
    }
  }

  String _formatConst(num? value) {
    if (value == null) return '--';
    if (value == value.roundToDouble()) return value.toInt().toString();
    return value.toStringAsFixed(1);
  }

  Widget _buildHeader(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: cs.primary.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cs.primary.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(Icons.show_chart, size: 18, color: cs.primary),
          const SizedBox(width: 8),
          Text(
            '当前定数',
            style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
          ),
          const Spacer(),
          Text(
            '${widget.currentLevel}  (${_formatConst(widget.currentValue)})',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: cs.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVersionRow(BuildContext context, String name, bool isLatest) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final data = _versionData[name];
    final dynamic value = data?['level_value'];
    final String? level = data?['level']?.toString();
    final num? numValue = value is num ? value : null;

    String? delta;
    Color deltaColor = cs.onSurfaceVariant;
    if (numValue != null && widget.currentValue != null) {
      final num diff = numValue - widget.currentValue!;
      if (diff > 0) {
        delta = '↑${_formatConst(diff.abs())}';
        deltaColor = const Color(0xFF43A047);
      } else if (diff < 0) {
        delta = '↓${_formatConst(diff.abs())}';
        deltaColor = const Color(0xFFE53935);
      } else {
        delta = '持平';
      }
    }

    final bool failed = _failedVersions.contains(name);
    final Color railColor = failed
        ? cs.error
        : (numValue == null ? cs.outlineVariant : deltaColor);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(10, 9, 12, 9),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(12),
        border: Border(left: BorderSide(color: railColor, width: 3)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        name,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: cs.onSurface,
                        ),
                      ),
                    ),
                    if (isLatest) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: cs.primary.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          '最新',
                          style: TextStyle(fontSize: 9, color: cs.primary),
                        ),
                      ),
                    ],
                  ],
                ),
                if (failed)
                  Text('获取失败', style: TextStyle(fontSize: 11, color: cs.error))
                else if (numValue == null)
                  Text(
                    '该版本未收录此谱面',
                    style: TextStyle(
                      fontSize: 11,
                      color: cs.onSurfaceVariant.withValues(alpha: 0.7),
                    ),
                  )
                else if (level != null && level != _formatConst(numValue))
                  Text(
                    'Lv.$level',
                    style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
                  ),
              ],
            ),
          ),
          if (delta != null) ...[
            Text(
              delta,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: deltaColor,
              ),
            ),
            const SizedBox(width: 10),
          ],
          Text(
            _formatConst(numValue),
            style: TextStyle(
              fontSize: numValue == null ? 14 : 19,
              fontWeight: FontWeight.w800,
              color: numValue == null
                  ? cs.onSurfaceVariant.withValues(alpha: 0.5)
                  : cs.onSurface,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final String? latestVersionName = _versionNames.isEmpty
        ? null
        : _versionNames.last;

    return Dialog(
      clipBehavior: Clip.antiAlias,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420, maxHeight: 560),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: cs.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(Icons.history, size: 18, color: cs.primary),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '历史定数',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: cs.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            _buildHeader(context),
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(child: CircularProgressIndicator()),
              )
            else
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = _versionNames.length - 1; i >= 0; i--)
                        _buildVersionRow(
                          context,
                          _versionNames[i],
                          _versionNames[i] == latestVersionName,
                        ),
                    ],
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
              child: Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('关闭'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
