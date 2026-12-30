import 'dart:convert';
import 'dart:developer';
import 'package:chusearchsong_flutter/function/writeandreadfun.dart';
import 'package:intl/intl.dart';
import 'package:chusearchsong_flutter/function/request.dart';
import 'package:chusearchsong_flutter/function/toolsfun/generateb50fun/generateb50.dart';
import 'package:chusearchsong_flutter/function/toolsfun/searchsongzxzrpagefun/songinfopagefun.dart';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

class _DiffChartData {
  const _DiffChartData({
    required this.diff,
    required this.players,
    required this.rankSections,
    required this.legendRankList,
    required this.lampSections,
    required this.legendLampList,
  });

  final String diff;
  final int players;
  final List<PieChartSectionData> rankSections;
  final List<Widget> legendRankList;
  final List<PieChartSectionData> lampSections;
  final List<Widget> legendLampList;
}

Future<Widget> buildChildren({required int songid, int? index}) async {
  try {
    final int requestedIndex = index ?? 0;
    final formatter = NumberFormat.percentPattern();
    final countFormatter = NumberFormat.decimalPattern();
    List zxzrsongs = SongDataStore.instance.zxzrSongsData;
    String? chunirecId;
    for (var i in zxzrsongs) {
      if (i['id'] == songid) {
        chunirecId = i['chunirec_id'];
        break;
      }
    }
    if (chunirecId == null) {
      return Builder(
        builder: (context) => _buildStateCard(
          context: context,
          icon: Icons.link_off_rounded,
          title: '暂无鸟率数据',
          message: '这首曲目还没有关联 Chunirec 记录。',
        ),
      );
    }
    String chunirecHtmlData = await requestChunirecSongInfoPage(chunirecId);
    Map<String, Map<String, dynamic>> diffData = parseUrecPdx(chunirecHtmlData);
    // print(diffData);
    final List<_DiffChartData> charts = [];

    for (var i in diffData.keys) {
      final num? rawPlayers = diffData[i]!['players'];
      if (rawPlayers == null || rawPlayers <= 0) {
        continue;
      }
      final double totalPlayers = rawPlayers.toDouble();
      //评级表
      List<PieChartSectionData> rankSections = [];
      List<Widget> legendRankList = [];
      double otherRank = totalPlayers;
      for (var j in diffData[i]!['rank'].keys) {
        final rankValue = diffData[i]!['rank'][j].toDouble();
        otherRank = otherRank - rankValue;
        final rankRatio = rankValue / totalPlayers;
        if (rankValue > 0) {
          rankSections.add(
            PieChartSectionData(
              radius: 46,
              title: formatter.format(rankRatio).replaceAll('p', '+'),
              titleStyle: _sectionTitleStyle(_rankColor(rank: j)),
              showTitle: rankRatio >= 0.05,
              value: rankValue,
              color: _rankColor(rank: j),
              cornerRadius: 5,
            ),
          );
        }
        legendRankList.add(
          Padding(
            padding: EdgeInsetsGeometry.only(
              bottom: 3,
              top: 3,
              left: 5,
              right: 5,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: _rankColor(rank: j),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  '${j.toUpperCase().replaceAll('P', '+')} ${(rankValue / totalPlayers * 100).toStringAsFixed(1)}%',
                  style: TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
        );
      }
      final otherRankRatio = otherRank / totalPlayers;
      if (otherRank > 0) {
        rankSections.add(
          PieChartSectionData(
            radius: 46,
            title: formatter.format(otherRankRatio).replaceAll('p', '+'),
            titleStyle: _sectionTitleStyle(_rankColor(rank: 'd')),
            showTitle: otherRankRatio >= 0.05,
            value: otherRank.toDouble(),
            color: _rankColor(rank: 'd'),
            cornerRadius: 5,
          ),
        );
      }
      legendRankList.add(
        Padding(
          padding: EdgeInsetsGeometry.only(
            bottom: 3,
            top: 3,
            left: 5,
            right: 5,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: _rankColor(rank: 'd'),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                'Other ${(otherRank / totalPlayers * 100).toStringAsFixed(1)}%',
                style: TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
      );
      //连击表
      List<PieChartSectionData> lampSections = [];
      List<Widget> legendLampList = [];
      double otherfc = totalPlayers;
      for (var j in diffData[i]!['lamp'].keys) {
        final lampValue = diffData[i]!['lamp'][j].toDouble();
        otherfc = otherfc - lampValue;
        final lampRatio = lampValue / totalPlayers;
        if (lampValue > 0) {
          lampSections.add(
            PieChartSectionData(
              radius: 46,
              title: formatter.format(lampRatio).replaceAll('p', '+'),
              titleStyle: _sectionTitleStyle(_fullcombocolor(fullcombo: j)),
              showTitle: lampRatio >= 0.05,
              value: lampValue,
              color: _fullcombocolor(fullcombo: j),
              cornerRadius: 5,
            ),
          );
        }
        legendLampList.add(
          Padding(
            padding: EdgeInsetsGeometry.only(
              bottom: 3,
              top: 3,
              left: 5,
              right: 5,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: _fullcombocolor(fullcombo: j),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  '${j.toUpperCase().replaceAll('P', '+')} ${(lampValue / totalPlayers * 100).toStringAsFixed(1)}%',
                  style: TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
        );
      }
      final otherfcRatio = otherfc / totalPlayers;
      if (otherfc > 0) {
        lampSections.add(
          PieChartSectionData(
            radius: 46,
            title: formatter.format(otherfcRatio).replaceAll('p', '+'),
            titleStyle: _sectionTitleStyle(_rankColor(rank: 'd')),
            showTitle: otherfcRatio >= 0.05,
            value: otherfc.toDouble(),
            color: _rankColor(rank: 'd'),
            cornerRadius: 5,
          ),
        );
      }
      legendLampList.add(
        Padding(
          padding: EdgeInsetsGeometry.only(
            bottom: 3,
            top: 3,
            left: 5,
            right: 5,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: _rankColor(rank: 'd'),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                'Other ${(otherfc / totalPlayers * 100).toStringAsFixed(1)}%',
                style: TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
      );
      charts.add(
        _DiffChartData(
          diff: i,
          players: rawPlayers.toInt(),
          rankSections: rankSections,
          legendRankList: legendRankList,
          lampSections: lampSections,
          legendLampList: legendLampList,
        ),
      );
    }

    if (charts.isEmpty) {
      return Builder(
        builder: (context) => _buildStateCard(
          context: context,
          icon: Icons.insights_rounded,
          title: '暂无鸟率数据',
          message: 'Chunirec 上还没有这首曲目的游玩记录。',
        ),
      );
    }

    final int initialIndex = requestedIndex <= 0
        ? 0
        : (requestedIndex >= charts.length
              ? charts.length - 1
              : requestedIndex);

    return Builder(
      builder: (context) {
        final ColorScheme cs = Theme.of(context).colorScheme;
        final bool isDark = Theme.of(context).brightness == Brightness.dark;
        final List<Widget> tabBars = [
          for (final chart in charts)
            Tab(
              height: 38,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: _legibleDiffColor(
                        diffcolor(diffindex: returnDiffIndex(diff: chart.diff)),
                        cs,
                      ),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    chart.diff,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
        ];
        final List<Widget> tabBarViews = [
          for (final chart in charts)
            ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 26),
              children: [
                _buildChartPanel(
                  cs: cs,
                  isDark: isDark,
                  icon: Icons.emoji_events_rounded,
                  title: '评级分布',
                  subtitle: 'Rank',
                  playerCount: countFormatter.format(chart.players),
                  sections: chart.rankSections,
                  legend: Wrap(
                    alignment: WrapAlignment.center,
                    children: chart.legendRankList,
                  ),
                ),
                const SizedBox(height: 14),
                _buildChartPanel(
                  cs: cs,
                  isDark: isDark,
                  icon: Icons.bolt_rounded,
                  title: '连击分布',
                  subtitle: 'Lamp',
                  playerCount: countFormatter.format(chart.players),
                  sections: chart.lampSections,
                  legend: Wrap(
                    alignment: WrapAlignment.center,
                    children: chart.legendLampList,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  '数据来源 Chunirec',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    color: cs.onSurfaceVariant.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
        ];

        return DefaultTabController(
          length: charts.length,
          initialIndex: initialIndex,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 6, 14, 2),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerHighest.withValues(
                      alpha: isDark ? 0.45 : 0.6,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: TabBar(
                    tabs: tabBars,
                    isScrollable: true,
                    tabAlignment: TabAlignment.center,
                    padding: EdgeInsets.zero,
                    labelPadding: const EdgeInsets.symmetric(horizontal: 14),
                    dividerHeight: 0,
                    indicatorSize: TabBarIndicatorSize.tab,
                    indicatorPadding: EdgeInsets.zero,
                    splashBorderRadius: BorderRadius.circular(12),
                    overlayColor: const WidgetStatePropertyAll(
                      Colors.transparent,
                    ),
                    labelColor: cs.onSurface,
                    unselectedLabelColor: cs.onSurfaceVariant,
                    indicator: BoxDecoration(
                      color: isDark ? cs.surfaceContainerHigh : cs.surface,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: isDark ? 0.35 : 0.08,
                          ),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(child: TabBarView(children: tabBarViews)),
            ],
          ),
        );
      },
    );
  } catch (e, strack) {
    log('$e\n$strack');
    return Builder(
      builder: (context) => _buildStateCard(
        context: context,
        icon: Icons.wifi_off_rounded,
        title: '数据加载失败',
        message: '请检查网络，或在关于界面更新最新最热歌曲数据后重试。',
        detail: '$e',
      ),
    );
  }
}

Widget _buildChartPanel({
  required ColorScheme cs,
  required bool isDark,
  required IconData icon,
  required String title,
  required String subtitle,
  required String playerCount,
  required List<PieChartSectionData> sections,
  required Widget legend,
}) {
  return Container(
    padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
    decoration: BoxDecoration(
      color: isDark
          ? cs.surfaceContainerLow.withValues(alpha: 0.55)
          : cs.surface.withValues(alpha: 0.78),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.4)),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.05),
          blurRadius: 14,
          offset: const Offset(0, 6),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: cs.primary.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(icon, size: 15, color: cs.primary),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: cs.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              decoration: BoxDecoration(
                color: cs.secondaryContainer.withValues(
                  alpha: isDark ? 0.6 : 0.85,
                ),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '共 $playerCount 人',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: cs.onSecondaryContainer,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 260),
            child: AspectRatio(
              aspectRatio: 1,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: PieChart(
                        PieChartData(
                          sectionsSpace: 3,
                          centerSpaceColor: Colors.transparent,
                          sections: sections,
                          pieTouchData: PieTouchData(enabled: false),
                        ),
                      ),
                    ),
                  ),
                  IgnorePointer(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          playerCount,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            height: 1.1,
                            color: cs.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '参与人数',
                          style: TextStyle(
                            fontSize: 10,
                            color: cs.onSurfaceVariant,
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
        const SizedBox(height: 12),
        legend,
      ],
    ),
  );
}

Widget _buildStateCard({
  required BuildContext context,
  required IconData icon,
  required String title,
  String? message,
  String? detail,
}) {
  final ColorScheme cs = Theme.of(context).colorScheme;
  return Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
          decoration: BoxDecoration(
            color: cs.surfaceContainerLow.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.4)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: cs.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 26, color: cs.primary),
              ),
              const SizedBox(height: 14),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: cs.onSurface,
                ),
              ),
              if (message != null) ...[
                const SizedBox(height: 6),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.5,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ],
              if (detail != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerHighest.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    detail,
                    style: TextStyle(
                      fontSize: 11,
                      height: 1.5,
                      color: cs.onSurfaceVariant,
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

TextStyle _sectionTitleStyle(Color background) {
  return TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w700,
    color: background.computeLuminance() > 0.55 ? Colors.black87 : Colors.white,
  );
}

Color _legibleDiffColor(Color color, ColorScheme cs) {
  final double background = cs.surface.computeLuminance();
  return (color.computeLuminance() - background).abs() < 0.1
      ? cs.onSurfaceVariant
      : color;
}

/// 从 chunirec HTML 中提取 urec_pdx 数据
Map<String, Map<String, dynamic>> parseUrecPdx(String html) {
  // 1. 用正则提取 <script id="urec_pdx"> 的内容
  final regex = RegExp(
    r'<script\s+id="urec_pdx"[^>]*>(.*?)</script>',
    dotAll: true,
  );
  final match = regex.firstMatch(html);
  if (match == null) throw Exception('未找到 urec_pdx 数据');

  final raw = match.group(1)!.trim();

  // 2. 按难度前缀拆分
  // 格式: B{...}'A{...}'E{...}'M{...}'
  final diffMap = <String, String>{};
  final diffRegex = RegExp(r"([BAEMUW])\{(.+?)\}'");
  for (final m in diffRegex.allMatches(raw)) {
    final diffKey = m.group(1)!; // B, A, E, M
    final jsonStr = '{${m.group(2)}}'; // 补全花括号
    diffMap[diffKey] = jsonStr;
  }

  // 3. 解析 JSON
  final result = <String, Map<String, dynamic>>{};
  const diffNames = {
    'B': 'BAS',
    'A': 'ADV',
    'E': 'EXP',
    'M': 'MAS',
    'U': 'ULT',
    'W': 'We',
  };
  for (final entry in diffMap.entries) {
    result[diffNames[entry.key]!] = jsonDecode(entry.value);
  }
  return result;
}

Color _rankColor({required String rank}) {
  if (rank == 'sssp') {
    return Colors.purple;
  } else if (rank == 'sss') {
    return Colors.purpleAccent;
  } else if (rank == 'ssp') {
    return Colors.pink;
  } else if (rank == 'ss') {
    return Colors.pinkAccent;
  } else if (rank == 'sp') {
    return Colors.lime;
  } else if (rank == 's') {
    return Colors.limeAccent;
  } else if (rank == 'aaa' || rank == 'aa' || rank == 'a') {
    return Colors.orange;
  } else if (rank == 'bbb' || rank == 'bb' || rank == 'b') {
    return Colors.lightBlue;
  } else if (rank == 'c') {
    return Colors.green;
  } else {
    return Colors.grey;
  }
}

Color _fullcombocolor({required String fullcombo}) {
  switch (fullcombo) {
    case 'fc':
      return Colors.yellow;
    case 'aj':
      return Colors.purpleAccent;
    case 'ajc':
      return Colors.deepPurpleAccent;
    default:
      return Colors.grey;
  }
}
