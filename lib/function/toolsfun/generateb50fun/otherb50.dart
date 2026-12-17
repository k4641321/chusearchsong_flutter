import 'dart:convert';
import 'dart:developer';

import 'package:chusearchsong_flutter/function/request.dart';
import 'package:chusearchsong_flutter/function/toolsfun/generateb50fun/generateb50.dart';
import 'package:chusearchsong_flutter/function/toolsfun/ratingcalculatorpagefun.dart';
import 'package:flutter/material.dart';

//历史版本曲目快照缓存，避免重复生成时反复请求近1MB的数据
final Map<int, Map<int, Map<String, dynamic>>> _historicalSnapshotCache = {};

//寸B50
Future<Widget> generateother50Body({
  required BuildContext context,
  required Map<String, dynamic> songsData,
  required Map<String, dynamic> playerdata,
  required List allscoredata,
  required String type,
  required String? genreorversion,
  required String thunderboltb50,
  required List versionlist,
  required int scorecount,
  required int historicalVersion,
  int? n50,
}) async {
  //筛选曲目
  List resultScoreList = [];
  List oldVersionScoreList = [];
  List newVersionScoreList = [];
  if (type == '寸50') {
    for (var i in allscoredata) {
      if (i['score'] < 1007500 && i['score'] >= 1007000) {
        resultScoreList.add(i);
      }
    }
  } else if (type == '寸鸟50') {
    for (var i in allscoredata) {
      if (i['score'] < 1009000 && i['score'] >= 1008900) {
        resultScoreList.add(i);
      }
    }
  } else if (type == '流派50') {
    for (var i in allscoredata) {
      for (var j in songsData['songs']) {
        if (i['id'] == j['id'] && j['genre'] == genreorversion) {
          resultScoreList.add(i);
          break;
        }
      }
    }
  } else if (type == '版本50') {
    for (var i in allscoredata) {
      for (var j in songsData['songs']) {
        if (i['id'] == j['id'] && j['version'] == int.parse(genreorversion!)) {
          resultScoreList.add(i);
          break;
        }
      }
    }
  } else if (type == '谱师50') {
    for (var i in allscoredata) {
      for (var j in songsData['songs']) {
        for (var k in j['difficulties']) {
          if (i['id'] == j['id'] && k['note_designer'] == genreorversion) {
            resultScoreList.add(i);
            break;
          }
        }
      }
    }
  } else if (type == '曲师50') {
    for (var i in allscoredata) {
      for (var j in songsData['songs']) {
        if (i['id'] == j['id'] && j['artist'] == genreorversion) {
          resultScoreList.add(i);
          break;
        }
      }
    }
  } else if (type == '世界末日50') {
    for (var i in allscoredata) {
      if (i['level_index'] == 5) {
        resultScoreList.add(i);
      }
    }
    resultScoreList.sort((a, b) => b['score'].compareTo(a['score']));
  } else if (type == '版本区间50') {
    for (var i in allscoredata) {
      for (var j in songsData['songs']) {
        if (i['id'] == j['id'] &&
            versionlist.contains(j['version'].toString())) {
          resultScoreList.add(i);
          break;
        }
      }
    }
  } else if (type == "历史版本50") {
    //一次性获取该版本的历史曲目快照（含历史定数），避免逐曲请求触发接口限流
    Map<int, Map<String, dynamic>> snapshotSongs = {};
    if (_historicalSnapshotCache.containsKey(historicalVersion)) {
      snapshotSongs = _historicalSnapshotCache[historicalVersion]!;
    } else {
      try {
        final snapshot = jsonDecode(
          await requestSongData(version: historicalVersion),
        );
        for (var song in (snapshot['songs'] as List)) {
          if (song is Map<String, dynamic>) {
            snapshotSongs[song['id']] = song;
          }
        }
        if (snapshotSongs.isNotEmpty) {
          _historicalSnapshotCache[historicalVersion] = snapshotSongs;
        }
      } catch (e) {
        log('历史版本曲目快照获取失败：$e', name: '历史版本50', level: 1000);
      }
    }

    //快照获取失败时退回当前版本曲目数据，保证至少能正常出图
    if (snapshotSongs.isEmpty) {
      for (var song in songsData['songs']) {
        if (song is Map<String, dynamic>) {
          snapshotSongs[song['id']] = song;
        }
      }
    } else {
      songsData['songs'] = snapshotSongs.values.toList();
    }

    double? historicalLevelValue(Map<String, dynamic> score) {
      final song = snapshotSongs[score['id']];
      if (song == null) return null;
      for (var k in (song['difficulties'] as List)) {
        if (k['difficulty'] == score['level_index']) {
          final value = k['level_value'];
          if (value is num && value > 0) return value.toDouble();
          return null;
        }
      }
      return null;
    }

    for (var i in allscoredata) {
      final song = snapshotSongs[i['id']];
      if (song == null) continue;
      if (song['version'] < historicalVersion) {
        oldVersionScoreList.add(i);
      } else {
        newVersionScoreList.add(i);
      }
    }

    //先按历史定数重算rating（复制后再改，避免污染全局成绩数据），再排序取前30/前20
    dynamic withHistoricalRating(dynamic score) {
      final copy = Map<String, dynamic>.from(score as Map);
      final levelValue = historicalLevelValue(copy);
      if (levelValue != null) {
        copy['rating'] = calculatorRating(
          scorestr: copy['score'].toString(),
          diffstr: levelValue.toString(),
        );
      }
      return copy;
    }

    oldVersionScoreList = oldVersionScoreList
        .map(withHistoricalRating)
        .toList();
    newVersionScoreList = newVersionScoreList
        .map(withHistoricalRating)
        .toList();

    oldVersionScoreList.sort((a, b) => b['rating'].compareTo(a['rating']));
    if (oldVersionScoreList.length > 30) {
      resultScoreList = oldVersionScoreList.sublist(0, 30);
    } else {
      resultScoreList = oldVersionScoreList;
    }
    newVersionScoreList.sort((a, b) => b['rating'].compareTo(a['rating']));
    if (newVersionScoreList.length > 20) {
      newVersionScoreList = newVersionScoreList.sublist(0, 20);
    }
  } else {
    resultScoreList = allscoredata;
  }
  if (type != '世界末日50') {
    resultScoreList.sort((a, b) => b['rating'].compareTo(a['rating']));
  }
  if (type == 'BN' && n50 != null) {
    n50 = n50.clamp(0, resultScoreList.length);
    resultScoreList = resultScoreList.sublist(0, n50);
  } else {
    if (resultScoreList.length > scorecount) {
      resultScoreList = resultScoreList.sublist(0, scorecount);
    }
  }

  //先定义所需的变量
  List<Widget> b50body = [];
  Widget b50 = Column(children: b50body);

  // final ScrollController _scrollController = ScrollController();
  double b30Rating = 0;

  //b50绘制
  List<Widget> b50rowbody = [];
  Widget b50row = Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: b50rowbody,
  );
  int row = 0;
  int songcount = 1;
  for (var i in resultScoreList) {
    b30Rating = b30Rating + i['rating'];
    if (type == '世界末日50') {
      if (i['level_index'] != 5) continue;
    } else {
      if (i['level_index'] == 5) continue;
    }
    String songname;
    if ((i['song_name'] as String).length > 14) {
      songname = i['song_name'].substring(0, 14) + '...';
    } else {
      songname = i['song_name'];
    }
    double diffvalue = 0;
    int originid = i['id'];
    for (var j in songsData['songs']) {
      if (i['id'] == j['id']) {
        for (var k in j['difficulties']) {
          if (i['level_index'] == k['difficulty']) {
            final levelValue = k['level_value'];
            diffvalue = levelValue is num ? levelValue.toDouble() : 0;
            if (type == '世界末日50') {
              originid = k['origin_id'];
            }
          }
        }
        break;
      }
    }

    double fontSize = 14;
    if (i['clear'] == 'catastrophy' && i['full_combo'] == null) {
      fontSize = 6;
    } else if (i['clear'] == 'absolute' && i['full_combo'] == null) {
      fontSize = 8;
    }

    if (!context.mounted) return Text('!context.mounted');
    b50rowbody.add(
      buildB50SongCard(
        songsData: songsData,
        i: i,
        fontSize: fontSize,
        diffvalue: diffvalue,
        songname: songname,
        songcount: songcount,
        context: context,
        orignid: originid,
      ),
    );
    if (row == 9 && thunderboltb50 != "横着的") {
      b50body.add(b50row);
      row = 0;
      b50rowbody = [];
      b50row = Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: b50rowbody,
      );
    } else {
      row++;
    }
    if (thunderboltb50 == '竖着的') {
      b50body.add(b50row);
      row = 0;
      b50rowbody = [];
      b50row = Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: b50rowbody,
      );
    }
    songcount++;
  }
  if (b50rowbody.isNotEmpty) {
    b50body.add(b50row);
  }

  //b50文字
  Widget b50text = buildB50Text(
    'B${resultScoreList.length}',
    (resultScoreList.isEmpty ? 0.0 : b30Rating / resultScoreList.length)
        .toStringAsFixed(2),
  );

  //b20
  Widget b20 = SizedBox.shrink();
  Widget b20text = SizedBox.shrink();
  double b20rating = 0;
  if (type == "历史版本50" && historicalVersion >= 23000) {
    //b20绘制

    List<Widget> b20body = [];
    b20 = Column(children: b20body);

    List<Widget> b20rowbody = [];
    Widget b20row = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: b20rowbody,
    );
    row = 0;
    for (var i in newVersionScoreList) {
      b20rating = b20rating + i['rating'];
      if (type == '世界末日50') {
        if (i['level_index'] != 5) continue;
      } else {
        if (i['level_index'] == 5) continue;
      }
      String songname;
      if ((i['song_name'] as String).length > 14) {
        songname = i['song_name'].substring(0, 14) + '...';
      } else {
        songname = i['song_name'];
      }
      double diffvalue = 0;
      int originid = i['id'];
      for (var j in songsData['songs']) {
        if (i['id'] == j['id']) {
          for (var k in j['difficulties']) {
            if (i['level_index'] == k['difficulty']) {
              final levelValue = k['level_value'];
              diffvalue = levelValue is num ? levelValue.toDouble() : 0;
              if (type == '世界末日50') {
                originid = k['origin_id'];
              }
            }
          }
          break;
        }
      }

      double fontSize = 14;
      if (i['clear'] == 'catastrophy' && i['full_combo'] == null) {
        fontSize = 6;
      } else if (i['clear'] == 'absolute' && i['full_combo'] == null) {
        fontSize = 8;
      }

      if (!context.mounted) return Text('!context.mounted');
      b20rowbody.add(
        buildB50SongCard(
          songsData: songsData,
          i: i,
          fontSize: fontSize,
          diffvalue: diffvalue,
          songname: songname,
          songcount: songcount,
          context: context,
          orignid: originid,
        ),
      );
      if (row == 9 && thunderboltb50 != "横着的") {
        b20body.add(b20row);
        row = 0;
        b20rowbody = [];
        b20row = Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: b20rowbody,
        );
      } else {
        row++;
      }
      if (thunderboltb50 == '竖着的') {
        b20body.add(b20row);
        row = 0;
        b20rowbody = [];
        b20row = Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: b20rowbody,
        );
      }
      songcount++;
    }

    //b20文字
    b20text = buildB50Text(
      'B20',
      (newVersionScoreList.isEmpty
              ? 0.0
              : b20rating / newVersionScoreList.length)
          .toStringAsFixed(2),
    );
  }

  //底部信息
  Widget fontter = buildB50Fontter(
    '$type B${type != 'BN' ? 50 : songcount - 1}',
  );

  //背景绘制
  double extraHeight = 0;
  double width = 5910 / 2;
  double height = 2900 / 2;

  if (b50body.length > 5 && thunderboltb50 != "竖着的") {
    extraHeight = 219 * (b50body.length - 5);
  }
  if (thunderboltb50 == '横着的') {
    width = 5910 / 2 + 285 * resultScoreList.length;
    height = 325;
  }
  if (thunderboltb50 == "竖着的") {
    height = 2900 / 2;
    extraHeight = extraHeight + 219 * resultScoreList.length;
    width = 5910 / 8 + 75;
  }

  Widget title = buildB50PlayerInfoWidget(
    playerdata: playerdata,
    rating: double.parse(
      ((b30Rating + b20rating) /
              (resultScoreList.length +
                  (historicalVersion >= 23000
                      ? newVersionScoreList.length
                      : 0)))
          .toStringAsFixed(2),
    ),
  );

  Widget result = Container(
    width: width,
    height: height + extraHeight,
    decoration: BoxDecoration(
      image: DecorationImage(
        image: AssetImage('res/background.png'),
        fit: BoxFit.cover,
      ),
    ),
    child: Center(
      child: thunderboltb50 == '横着的'
          ? Column(
              children: [
                Row(children: [title, b50text, b50]),
                fontter,
              ],
            )
          : Column(children: [title, b50text, b50, b20text, b20, fontter]),
    ),
  );

  return result;
}
