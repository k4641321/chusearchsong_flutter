import 'dart:developer';
import 'dart:convert';
import 'package:chusearchsong_flutter/function/toolsfun/searchcollectiblespagefun.dart';
import 'package:chusearchsong_flutter/function/writeandreadfun.dart';
import 'package:chusearchsong_flutter/pages/songinfopages/songratepage.dart';
import 'package:chusearchsong_flutter/pages/toolspages/tools/ratingcalculatorpage.dart';
import 'package:flutter/material.dart';
import 'package:marquee/marquee.dart';
import '../commonfun.dart';
import '../request.dart';
import '../../pages/toolspages/tools/faulttoterantcomputationpage.dart';
import '../../pages/songinfopages/scorehistorypage.dart';
import '../../pages/songinfopages/rankinglistpage.dart';
import '../../pages/songinfopages/chartviewpage.dart';

List<Widget> returnDiffTabBar({required Map song}) {
  List<Widget> result = [];
  List diff = song['difficulties'];
  for (var i in diff) {
    switch (i['difficulty']) {
      case 0:
        result.add(const Text('BAS', style: TextStyle(color: Colors.green)));
        break;
      case 1:
        result.add(const Text('ADV', style: TextStyle(color: Colors.orange)));
        break;
      case 2:
        result.add(const Text('EXP', style: TextStyle(color: Colors.red)));
        break;
      case 3:
        result.add(const Text('MAS', style: TextStyle(color: Colors.purple)));
        break;
      case 4:
        result.add(const Text('ULT'));
        break;
      case 5:
        result.add(
          const Text('World\'s End', style: TextStyle(color: Colors.pink)),
        );
        break;
      default:
        result.add(const Text('Unknown'));
    }
  }
  return result;
}

Future<Widget> returnscore({
  required int song,
  required int i,
  required Color corlor,
  required BuildContext context,
}) async {
  //加载成绩
  Widget result = const Text('无成绩');
  try {
    List allscore = SongDataStore.instance.playerAllScore;

    // print(i);
    if (!context.mounted) return result;
    for (var j in allscore) {
      // print('${j['id']},$song');
      if (j['id'] == song) {
        // print('${j['id']},$song');
        if (j['level_index'] == i) {
          result = InkWell(
            onLongPress: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (builder) =>
                    ScoreHistoryPage(songid: song, diffindex: i),
              ),
            ),
            child: Padding(
              padding: EdgeInsetsGeometry.all(10),
              child: Card(
                color: corlor,
                child: Padding(
                  padding: EdgeInsetsGeometry.all(8),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Icon(Icons.star),
                          Text(
                            '最佳成绩',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: Text.rich(
                              TextSpan(
                                text: 'Score\n',
                                children: [
                                  TextSpan(
                                    text: '${j['score']}',
                                    style: TextStyle(
                                      fontSize: 35,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onPrimary,
                                    ),
                                  ),
                                ],
                              ),
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 15),
                            ),
                          ),
                        ],
                      ),
                      const Divider(),
                      Row(
                        children: [
                          Icon(
                            Icons.trending_up,
                            size: 18,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          SizedBox(width: 4),
                          SizedBox(
                            width: 125,
                            child: const Text(
                              'Rating：',
                              style: TextStyle(fontSize: 15),
                            ),
                          ),
                          SizedBox(width: 50),
                          Expanded(
                            child: Text(
                              '${j['rating']}',
                              style: const TextStyle(fontSize: 15),
                            ),
                          ),
                        ],
                      ),
                      const Divider(),
                      Row(
                        children: [
                          Icon(
                            Icons.bolt,
                            size: 18,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          SizedBox(width: 4),
                          SizedBox(
                            width: 125,
                            child: const Text(
                              'Over_power：',
                              style: TextStyle(fontSize: 15),
                            ),
                          ),
                          SizedBox(width: 50),
                          Expanded(
                            child: Text(
                              '${j['over_power']}',
                              style: const TextStyle(fontSize: 15),
                            ),
                          ),
                        ],
                      ),
                      const Divider(),
                      Row(
                        children: [
                          Icon(
                            Icons.check_circle,
                            size: 18,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          SizedBox(width: 4),
                          SizedBox(
                            width: 125,
                            child: const Text(
                              'Clear：',
                              style: TextStyle(fontSize: 15),
                            ),
                          ),
                          SizedBox(width: 50),
                          Expanded(
                            child: Text(
                              '${j['clear']}',
                              style: const TextStyle(fontSize: 15),
                            ),
                          ),
                        ],
                      ),
                      const Divider(),
                      Row(
                        children: [
                          Icon(
                            Icons.auto_awesome,
                            size: 18,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          SizedBox(width: 4),
                          SizedBox(
                            width: 125,
                            child: const Text(
                              'Full Combo：',
                              style: TextStyle(fontSize: 15),
                            ),
                          ),
                          SizedBox(width: 50),
                          Expanded(
                            child: Text(
                              '${j['full_combo']}',
                              style: const TextStyle(fontSize: 15),
                            ),
                          ),
                        ],
                      ),
                      const Divider(),
                      Row(
                        children: [
                          Icon(
                            Icons.link,
                            size: 18,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          SizedBox(width: 4),
                          SizedBox(
                            width: 125,
                            child: const Text(
                              'Full Chain：',
                              style: TextStyle(fontSize: 15),
                            ),
                          ),
                          SizedBox(width: 50),
                          Expanded(
                            child: Text(
                              '${j['full_chain']}',
                              style: const TextStyle(fontSize: 15),
                            ),
                          ),
                        ],
                      ),
                      const Divider(),
                      Row(
                        children: [
                          Icon(
                            Icons.military_tech,
                            size: 18,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          SizedBox(width: 4),
                          SizedBox(
                            width: 125,
                            child: const Text(
                              'Rank：',
                              style: TextStyle(fontSize: 15),
                            ),
                          ),
                          SizedBox(width: 50),
                          Expanded(
                            child: Text(
                              (j['rank'] as String)
                                  .replaceFirst('p', '+')
                                  .toUpperCase(),
                              style: const TextStyle(fontSize: 15),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }
      }
    }
    return result;
  } catch (e) {
    return result;
  }
}

Future<List<Widget>> returnDiffTabBarView({
  required Map<String, dynamic> songbasedata,
  required Color color,
  required BuildContext context,
}) async {
  List<Widget> result = [];
  try {
    Map<String, dynamic> songInfo = await requestSongInfo(
      id: songbasedata['id'],
    );
    List diffs = songInfo['difficulties'];
    //添加谱面信息
    if (!context.mounted) return result;
    for (var i = 0; i < diffs.length; i++) {
      var song2 = diffs[i];
      List<Widget> result2 = [];
      result2.add(
        InkWell(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => ChartViewPage(
                songid: songbasedata['id'],
                diffindex: song2['difficulty'],
              ),
            ),
          ),
          onLongPress: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => FaulttoterantcomputationPage(
                totaltap: song2['notes']['total'],
              ),
            ),
          ),
          child: Padding(
            padding: EdgeInsetsGeometry.all(10),
            child: Card(
              color: color,
              child: Padding(
                padding: EdgeInsetsGeometry.all(8),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Icon(Icons.queue_music),
                        Text(
                          '谱面信息',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    InkWell(
                      onLongPress: () => copytext(
                        text: song2['note_designer'].toString(),
                        context: context,
                      ),
                      child: Text(
                        '谱师:       ${song2['note_designer']}',
                        textAlign: TextAlign.start,
                      ),
                    ),
                    const Divider(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (context) => RatingCalculator(
                                  count: song2['level_value'].toDouble(),
                                ),
                              ),
                            ),
                            child: Text.rich(
                              TextSpan(
                                text: '定数\n',
                                children: [
                                  TextSpan(
                                    text: '${song2['level_value']}',
                                    style: TextStyle(
                                      fontSize: 35,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onPrimary,
                                    ),
                                  ),
                                ],
                              ),
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 15),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Divider(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _noteWidget(
                          context: context,
                          song2: song2,
                          notetype: 'total',
                        ),
                        _noteWidget(
                          context: context,
                          song2: song2,
                          notetype: 'tap',
                        ),
                        _noteWidget(
                          context: context,
                          song2: song2,
                          notetype: 'hold',
                        ),
                        _noteWidget(
                          context: context,
                          song2: song2,
                          notetype: 'slide',
                        ),
                        _noteWidget(
                          context: context,
                          song2: song2,
                          notetype: 'air',
                        ),
                        _noteWidget(
                          context: context,
                          song2: song2,
                          notetype: 'flick',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      if (!context.mounted) {
        result.add(Column(children: result2));
        return result;
      }
      //添加成绩信息
      result2.insert(
        0,
        await returnscore(
          song: songbasedata['id'],
          i: i,
          corlor: color,
          context: context,
        ),
      );
      //排行榜按钮
      if (!context.mounted) {
        result.add(Column(children: result2));
        return result;
      }
      result2.insert(
        0,
        Row(
          children: [
            Expanded(
              child: TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (builder) => RankingListPage(
                        songid: songbasedata['id'],
                        levelindex: i,
                      ),
                    ),
                  );
                },
                child: Text(
                  '查看排行榜',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
            ),
            // Expanded(
            //   child: TextButton(
            //     onPressed: () {
            //       Navigator.push(
            //         context,
            //         MaterialPageRoute(
            //           builder: (builder) =>
            //               Songratepage(songid: songbasedata['id'], index: i),
            //         ),
            //       );
            //     },
            //     child: Text(
            //       '查看Chunirec鸟率',
            //       style: TextStyle(
            //         color: Theme.of(context).colorScheme.onSurface,
            //       ),
            //     ),
            //   ),
            // ),
          ],
        ),
      );
      result2.insert(
        0,
        Row(
          children: [
            Expanded(
              child: TextButton(
                onPressed: () {
                  final levelValue = song2['level_value'];
                  showDialog(
                    context: context,
                    builder: (dialogContext) => HistoricalConstDialog(
                      songid: songbasedata['id'],
                      diffindex: song2['difficulty'],
                      currentLevel: '${song2['level'] ?? ''}',
                      currentValue: levelValue is num ? levelValue : null,
                    ),
                  );
                },
                child: Text(
                  '查看历史定数',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
      result.add(Column(children: result2));
    }
  } catch (e, strack) {
    int length = songbasedata['difficulties'].length;
    for (var i = 0; i < length; i++) {
      List<Widget> result2 = [];
      result2.add(
        Row(children: [Expanded(child: Text('获取谱面信息失败,$e\n $strack'))]),
      );
      if (!context.mounted) {
        result.add(Column(children: result2));
        return result;
      }
      result2.insert(
        0,
        await returnscore(
          song: songbasedata['id'],
          i: i,
          corlor: color,
          context: context,
        ),
      );
      if (!context.mounted) {
        result.add(Column(children: result2));
        return result;
      }
      result2.insert(
        0,
        Row(
          children: [
            Expanded(
              child: TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (builder) => RankingListPage(
                        songid: songbasedata['id'],
                        levelindex: i,
                      ),
                    ),
                  );
                },
                child: Text(
                  '查看排行榜',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
            ),
            Expanded(
              child: TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (builder) =>
                          Songratepage(songid: songbasedata['id'], index: i),
                    ),
                  );
                },
                child: Text(
                  '查看Chunirec鸟率',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
      result.add(Column(children: result2));
    }
    log('$e', name: 'songinfopagefun.dart', level: 1000);
    return result;
  }

  return result;
}

Future<List<Widget>> returnSongInformation({
  required int songid,
  required BuildContext context,
  required Color color,
}) async {
  try {
    List<Widget> information = [];
    Map<String, dynamic> songInfo = {};
    songInfo = await requestSongInfo(id: songid);
    if (songInfo.isNotEmpty) {
      if (songInfo.keys.contains('map')) {
        information.add(const Divider());
        information.add(
          InkWell(
            onLongPress: () =>
                copytext(text: songInfo['map'], context: context),
            child: Row(
              children: [
                Icon(Icons.map, size: 18, color: color),
                SizedBox(width: 4),
                SizedBox(
                  width: 100,
                  child: const Text('所属地图: ', style: TextStyle(fontSize: 15)),
                ),
                SizedBox(width: 50),
                Expanded(
                  child: Text(
                    songInfo['map'],
                    style: const TextStyle(fontSize: 15),
                  ),
                ),
              ],
            ),
          ),
        );
      }
      if (songInfo.keys.contains('locked')) {
        late String iflock;
        late IconData lockicon;
        if (songInfo['locked'] == true) {
          iflock = '需解锁';
          lockicon = Icons.lock;
        } else {
          iflock = '无需解锁';
          lockicon = Icons.lock_open;
        }
        information.add(const Divider());
        information.add(
          Row(
            children: [
              Icon(lockicon, size: 18, color: color),
              SizedBox(width: 4),
              SizedBox(
                width: 100,
                child: const Text('是否需要解锁: ', style: TextStyle(fontSize: 15)),
              ),
              SizedBox(width: 50),
              Expanded(
                child: Text(iflock, style: const TextStyle(fontSize: 15)),
              ),
            ],
          ),
        );
      }
      if (songInfo.keys.contains('rights')) {
        information.add(const Divider());
        information.add(
          InkWell(
            onLongPress: () =>
                copytext(text: songInfo['rights'], context: context),
            child: Row(
              children: [
                Icon(Icons.copyright, size: 18, color: color),
                SizedBox(width: 4),
                SizedBox(
                  width: 80,
                  child: const Text('版权: ', style: TextStyle(fontSize: 15)),
                ),
                SizedBox(width: 50),
                Expanded(
                  child: Text(
                    '${songInfo['rights']}',
                    style: const TextStyle(fontSize: 15),
                  ),
                ),
              ],
            ),
          ),
        );
      }
      if (information.isEmpty) {
        information.add(Text('无'));
      }
      information.insert(0, SizedBox(height: 10));
      information.insert(
        0,
        Row(
          children: [
            Text(
              '其余信息',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      );
      return information;
    } else {
      return [
        Row(
          children: [
            Text(
              '其余信息',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        Text('获取其余信息失败'),
      ];
    }
  } catch (e, strack) {
    log('error $e', name: 'fun.dart', level: 1000);
    return [
      Row(
        children: [
          Text(
            '其余信息',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ],
      ),
      Text('请求失败 $e\n $strack', style: const TextStyle(fontSize: 15)),
    ];
  }
}

//别名
Future<List<Widget>> returnAlias({
  required int id,
  required BuildContext context,
  required Color color,
}) async {
  List<Widget> result = [];
  try {
    Map<String, dynamic> aliasjson = SongDataStore.instance.aliasData;
    List alias = aliasjson['aliases'];
    for (var i in alias) {
      if (i['song_id'] == id) {
        List songalias = i['aliases'];
        for (var j in songalias) {
          result.add(
            InkWell(
              onLongPress: () => copytext(text: j.toString(), context: context),
              child: Container(
                padding: EdgeInsets.all(4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: color),
                ),
                child: Text('$j'),
              ),
            ),
          );
          // result.add(const Divider());
        }
      }
    }
    if (result.isEmpty) {
      result.add(Text('无'));
    }
    result.insert(0, SizedBox(height: 10));
    result.insert(
      0,
      Row(
        children: [
          Text(
            '别名',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  } catch (e) {
    log('$e', name: 'songinfopagefun.dart', level: 1000);
    result = [
      Row(
        children: [
          Text(
            '别名',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ],
      ),
      Text('获取别名失败'),
    ];
  }

  return result;
}

Future<List<Widget>> returnRelatedCollectibles({
  required int id,
  required BuildContext context,
}) async {
  List<Widget> result = [];
  try {
    String requestresultstr = await requestRelatedCollectibles(id: id);
    List requestresult = json.decode(requestresultstr);
    if (requestresult.isEmpty) {
      result.add(Text('无'));
    } else {
      if (!context.mounted) {
        result = [
          Row(
            children: [
              Text(
                '关联收藏品',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          SizedBox(height: 10),
          const Divider(),
          Text('无'),
        ];
        return result;
      }
      for (var i in requestresult) {
        List<Widget> result2 = await searchCollectibles(
          searchtext: i['id'].toString(),
          context: context,
          searchtype: i['type'],
          isSonginfo: true,
        );
        // result2.insert(0, const Divider());
        result.addAll(result2);
        // log('执行');
      }
    }
  } catch (e, strack) {
    result.add(Text('错误 $e\n $strack'));
  }
  result.insert(0, SizedBox(height: 10));
  result.insert(
    0,
    Row(
      children: [
        Text(
          '关联收藏品',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ],
    ),
  );
  return result;
}

Future<Widget> returnChartInfoAndSocre({
  required Map<String, dynamic> songbasedata,
  required Color color,
  required BuildContext context,
}) async {
  if (!context.mounted) {
    return const Text('加载失败');
  }
  List<Widget> children = await returnDiffTabBarView(
    songbasedata: songbasedata,
    color: color,
    context: context,
  );
  Widget result = DefaultTabController(
    initialIndex: songbasedata['difficulties'].length >= 3 ? 3 : 0,
    length: songbasedata['difficulties'].length,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TabBar(tabs: returnDiffTabBar(song: songbasedata)),
        SizedBox(height: 700, child: TabBarView(children: children)),
      ],
    ),
  );
  return result;
}

Widget autoMarqueeText(String text) {
  return LayoutBuilder(
    builder: (context, constraints) {
      final String titleText = text;
      final TextStyle titleStyle =
          Theme.of(context).appBarTheme.titleTextStyle ??
          const TextStyle(fontWeight: FontWeight.bold);

      // 测量文字实际宽度
      final TextPainter painter = TextPainter(
        text: TextSpan(text: titleText, style: titleStyle),
        maxLines: 1,
        textDirection: TextDirection.ltr,
      )..layout();
      final bool isOverflow = painter.width > constraints.maxWidth;

      return SizedBox(
        height: kToolbarHeight,
        child: isOverflow
            ? Marquee(
                text: titleText,
                style: titleStyle,
                velocity: 40, // 滚动速度
                blankSpace: 50, // 首尾间隔
                pauseAfterRound: const Duration(seconds: 1),
              )
            : Center(
                child: Text(
                  titleText,
                  style: titleStyle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
      );
    },
  );
}

/// 展示同一难度谱面在各个历史版本中的定数变化。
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
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: cs.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(Icons.show_chart, size: 16, color: cs.primary),
          const SizedBox(width: 6),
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
    final cs = Theme.of(context).colorScheme;
    final data = _versionData[name];
    final value = data?['level_value'];
    final level = data?['level']?.toString();
    final num? numValue = value is num ? value : null;

    String? delta;
    Color deltaColor = cs.onSurfaceVariant;
    if (numValue != null && widget.currentValue != null) {
      final diff = numValue - widget.currentValue!;
      if (diff > 0) {
        delta = '↑${_formatConst(diff.abs())}';
        deltaColor = Colors.green;
      } else if (diff < 0) {
        delta = '↓${_formatConst(diff.abs())}';
        deltaColor = Colors.red;
      } else {
        delta = '持平';
      }
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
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
                if (_failedVersions.contains(name))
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
              fontSize: numValue == null ? 14 : 18,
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
    final cs = Theme.of(context).colorScheme;
    final latestVersionName = _versionNames.isEmpty ? null : _versionNames.last;
    return AlertDialog(
      title: Row(
        children: [
          Icon(Icons.history, size: 20, color: cs.primary),
          const SizedBox(width: 8),
          const Text('历史定数', style: TextStyle(fontSize: 17)),
        ],
      ),
      content: SizedBox(
        width: 320,
        child: _loading
            ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: CircularProgressIndicator()),
              )
            : SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildHeader(context),
                    const SizedBox(height: 8),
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
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('关闭'),
        ),
      ],
    );
  }
}

// Widget returnappropriateimagewidget({
//   required BuildContext context,
//   required String url,
// }) {
//   if (MediaQuery.of(context).size.width > MediaQuery.of(context).size.height) {
//     return
//   }
// }

Widget _noteWidget({
  required BuildContext context,
  required Map<String, dynamic> song2,
  required String notetype,
}) {
  return Expanded(
    child: Padding(
      padding: EdgeInsetsGeometry.all(3),
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(
            context,
          ).colorScheme.onPrimaryContainer.withValues(alpha: 0.2),
          border: Border.all(
            width: 1,
            color: Theme.of(context).colorScheme.outline,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text.rich(
          TextSpan(
            text: '${notetype[0].toUpperCase()}${notetype.substring(1)}\n',
            children: [
              TextSpan(
                text: '${song2['notes'][notetype]}',
                style: TextStyle(
                  fontSize: 15,
                  color: Theme.of(context).colorScheme.onPrimary,
                ),
              ),
            ],
          ),
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 10),
        ),
      ),
    ),
  );
}
