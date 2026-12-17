import 'dart:developer';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:chusearchsong_flutter/function/commonfun.dart';
import 'package:chusearchsong_flutter/function/toolsfun/levelcompletionprogresspagefun/sharelevelcompletionprogresspagefun.dart';
import 'package:chusearchsong_flutter/function/writeandreadfun.dart';
import 'package:chusearchsong_flutter/pages/homepages/playeroverviewcard.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class Indexpage extends StatefulWidget {
  const Indexpage({super.key});

  @override
  State<Indexpage> createState() => _IndexpageState();
}

class _IndexpageState extends State<Indexpage> {
  Map<String, dynamic> playerInfoData = {};
  String _filter = 'week';
  Map<String, dynamic> weekData = {};
  Map<String, dynamic> monthData = {};
  Map<String, dynamic> songsData = {};
  List<Widget> weekWidgets = [Text('加载中...')];
  List<Widget> monthWidgets = [Text('加载中...')];
  List<Widget> listChildren = [];
  bool isLoading = true;
  final ScrollController _scrollController = ScrollController();

  Widget _buildJacket(int songid, {required double size}) {
    final String url = 'https://assets2.lxns.net/chunithm/jacket/$songid.png';
    final Widget image = kIsWeb
        ? Image.network(
            url,
            height: size,
            width: size,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) =>
                Icon(Icons.music_note_rounded, size: size / 2),
          )
        : CachedNetworkImage(
            imageUrl: url,
            height: size,
            width: size,
            fit: BoxFit.cover,
            errorWidget: (context, url, error) =>
                Icon(Icons.music_note_rounded, size: size / 2),
          );

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(width: size, height: size, child: image),
    );
  }

  Widget _buildRankTrend(Map<String, dynamic> songData, ColorScheme cs) {
    final dynamic rank = songData['rank'];
    final dynamic previousRank = songData['previous_rank'];
    if (previousRank == null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
        decoration: BoxDecoration(
          color: cs.primary.withAlpha(38),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          'NEW',
          style: TextStyle(
            fontSize: 9,
            height: 1.3,
            letterSpacing: 0.6,
            fontWeight: FontWeight.w800,
            color: cs.primary,
          ),
        ),
      );
    }
    if (rank == previousRank) {
      return Icon(Icons.remove_rounded, size: 14, color: cs.outline);
    }
    final int diff = ((previousRank as num) - (rank as num)).toInt();
    final bool up = diff > 0;
    final Color color = up ? Colors.green.shade600 : Colors.red.shade600;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          up ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
          size: 12,
          color: color,
        ),
        Text(
          '${diff.abs()}',
          style: TextStyle(
            fontSize: 11,
            height: 1.2,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildWeekSongCard(
    Map<String, dynamic> songData,
    BuildContext context,
  ) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    int songid = songData['id'];
    Map<String, dynamic> songbasedata = {};
    for (var j in songsData['songs']) {
      if (songData['id'] == j['id']) {
        songbasedata = j;
        if (((j['difficulties'] as List).last as Map).containsKey(
          'origin_id',
        )) {
          songid = ((j['difficulties'] as List).last as Map)['origin_id'];
        }
        break;
      }
    }

    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      color: cs.surfaceContainerHigh.withAlpha(225),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: cs.outlineVariant.withAlpha(50), width: 0.8),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          interSongInfo(
            songbasedata: songbasedata,
            songsData: songsData,
            context: context,
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              _buildJacket(songid, size: 62),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${songData['title']}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${songData['artist']}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.2,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: diffcolor(
                              diffindex: songData['level_index'],
                            ),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '${songData['level']}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              height: 1.3,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 46,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${songData['rank']}',
                      style: TextStyle(
                        fontSize: 19,
                        height: 1.1,
                        fontWeight: FontWeight.w800,
                        color:
                            (songData['rank'] is num && songData['rank'] <= 3)
                            ? cs.primary
                            : cs.onSurface,
                      ),
                    ),
                    const SizedBox(height: 3),
                    _buildRankTrend(songData, cs),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
      child: Row(
        children: [
          Icon(icon, size: 20, color: cs.primary),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> init() async {
    try {
      playerInfoData = await (await ReadData.create()).readPlayerInfoData();
      songsData = SongDataStore.instance.songsData;
      if (weekData.isEmpty || monthData.isEmpty) {
        await SongDataStore.instance.loadWeekData();
        weekData = SongDataStore.instance.weekData;
        monthData = SongDataStore.instance.monthData;
      } else {
        weekData = SongDataStore.instance.weekData;
        monthData = SongDataStore.instance.monthData;
      }
      // weekData = jsonDecode(await requestHotSong('week'))['data'];
      // monthData = jsonDecode(await requestHotSong('month'))['data'];
      setState(() {});
      _update();
    } catch (e, s) {
      log('$e\n$s');
    }
  }

  Future<void> _update() async {
    if (isLoading == true) {
      List<Widget> weekWidgetsResult = [];
      for (var i in weekData['songs']) {
        weekWidgetsResult.add(
          _buildWeekSongCard(Map<String, dynamic>.from(i), context),
        );
      }
      List<Widget> weekWonthResult = [];
      for (var i in monthData['songs']) {
        weekWonthResult.add(
          _buildWeekSongCard(Map<String, dynamic>.from(i), context),
        );
      }
      weekWidgets = weekWidgetsResult;
      monthWidgets = weekWonthResult;
    }
    setState(() {
      if (_filter == 'week') {
        listChildren = weekWidgets;
      } else {
        listChildren = monthWidgets;
      }
    });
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
        title: const Text(
          '主页',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        titleSpacing: 20,
      ),
      body: Scrollbar(
        controller: _scrollController,
        child: SingleChildScrollView(
          controller: _scrollController,
          padding: const EdgeInsets.only(bottom: 110),
          child: Column(
            children: [
              PlayerOverviewCard(playerData: playerInfoData),
              _buildSectionHeader('热门歌曲', Icons.local_fire_department_rounded),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    color: cs.surfaceContainerHigh.withAlpha(150),
                  ),
                  child: SegmentedButton<String>(
                    style: SegmentedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      foregroundColor: cs.onSurfaceVariant,
                      selectedBackgroundColor: cs.primary,
                      selectedForegroundColor: cs.onPrimary,
                      side: BorderSide.none,
                      visualDensity: VisualDensity.compact,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    segments: const [
                      ButtonSegment(value: 'week', label: Text('周')),
                      ButtonSegment(value: 'month', label: Text('月')),
                    ],
                    selected: {_filter},
                    onSelectionChanged: (Set<String> newSelection) {
                      setState(() {
                        _filter = newSelection.first; // 单选时取第一个
                      });
                      _update();
                    },
                  ),
                ),
              ),
              const SizedBox(height: 6),
              ListView(
                physics: const NeverScrollableScrollPhysics(),
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                children: listChildren,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
