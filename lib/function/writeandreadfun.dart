import 'dart:convert';
import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:flutter_local_db/flutter_local_db.dart';
import 'request.dart';

/// 递归规整 JSON 数据：
/// Web(DDC) 上 jsonDecode/LocalDB 读出的 Map 键类型是 Object?，
/// 传给 Map String, dynamic 参数会抛 TypeError，这里统一转为键为 String 的 Map
dynamic normalizeJson(dynamic value) {
  if (value is Map) {
    return value.map((k, v) => MapEntry(k.toString(), normalizeJson(v)));
  }
  if (value is List) {
    return value.map(normalizeJson).toList();
  }
  return value;
}

class WriteData {
  WriteData._();

  static Future<WriteData> create() async {
    return WriteData._();
  }

  Future<void> writeLinkedVerseData() async {
    String result = await requestLinkedVerseData(
      SongDataStore.instance.backendUrl,
    );
    await LocalDB.Post('LinkedVerseData', jsonDecode(result));
    log('LinkedVerse完成');
  }

  Future<void> writePlateData() async {
    String result = await requestPlatesData();
    await LocalDB.Post('PlatesData', jsonDecode(result));
    log('名牌版完成');
  }

  Future<void> writeIconsData() async {
    String result = await requestIconsData();
    await LocalDB.Post('IconsData', jsonDecode(result));
    log('头像完成');
  }

  Future<void> writeTrophiesData() async {
    String result = await requestTrophiesData();
    await LocalDB.Post('TrophiesData', jsonDecode(result));
    log('称号完成');
  }

  Future<void> writeCharactersData() async {
    String result = await requestCharactersData();
    await LocalDB.Post('CharactersData', jsonDecode(result));
    log('角色完成');
  }

  Future<void> writeSongsData() async {
    String result = await requestSongData();
    await LocalDB.Post('SongsData', jsonDecode(result));
    log('歌曲数据完成');
  }

  Future<void> writeWahlapLobbyData() async {
    String result = await requestWahlapLobbyData();
    await LocalDB.Post('WahlapLobbyData', {
      "WahlapLobbyData": jsonDecode(result),
    });
    log('华立机厅数据完成');
  }

  Future<void> writeAliasData() async {
    String result = await requestAliasData();
    await LocalDB.Post('AliasData', jsonDecode(result));
    log('别名完成');
  }

  Future<void> writezxzrSongsData() async {
    log('请求reiwaf5sisongs');
    List zxzrsongslist = await requestreiwaf5sisongs(
      SongDataStore.instance.backendUrl,
    );
    List chunirecall = jsonDecode(zxzrsongslist[1]);
    List chunithmrecord = jsonDecode(zxzrsongslist[0]);
    log('请求beerpsisongs');
    List beerpsisongs = jsonDecode(await requestbeerpsisongs());

    log('添加未拥有的曲目');
    List intlidList = [];
    int idx = -1;
    for (var i in beerpsisongs) {
      intlidList.add(i['id']);
    }
    for (var i in chunirecall) {
      if (!(i['meta'] as Map).containsKey('idx')) {
        List chartsList = [];
        List chartdiffList = (i['data'] as Map).keys.toList();
        for (var j in chartdiffList) {
          chartsList.add({
            "difficulty": j,
            "level": "${i['data'][j]['level']}",
            "const": i['data'][j]['const'],
            "charter": null,
            "version": null,
            "sdvxin_url": null,
            "available": true,
            "notecounts": {
              "total": i['data'][j]['maxcombo'],
              "tap": null,
              "hold": null,
              "slide": null,
              "air": null,
              "flick": null,
            },
          });
        }
        beerpsisongs.add({
          "id": idx,
          "chunirec_id": i['meta']['id'],
          "title": i['meta']['title'],
          "aliases": [],
          "artist": i['meta']['artist'],
          "genre": i['meta']['genre'],
          "release": i['meta']['release'],
          "version": null,
          "jacket_url":
              "https://chunithm-net-eng.com/mobile/img/${i['meta']['img']}.jpg",
          "duration": null,
          "bpm": {
            "min": i['meta']['bpm'],
            "max": i['meta']['bpm'],
            "mode": i['meta']['bpm'],
          },
          "availability": {"intl": false, "jp": true},
          "charts": chartsList,
        });
        idx--;
        continue;
      }
      if (!intlidList.contains(int.parse(i['meta']['idx']))) {
        List chartsList = [];
        List chartdiffList = (i['data'] as Map).keys.toList();
        for (var j in chartdiffList) {
          chartsList.add({
            "difficulty": j,
            "level": "${i['data'][j]['level']}",
            "const": i['data'][j]['const'],
            "charter": null,
            "version": null,
            "sdvxin_url": null,
            "available": true,
            "notecounts": {
              "total": i['data'][j]['maxcombo'],
              "tap": null,
              "hold": null,
              "slide": null,
              "air": null,
              "flick": null,
            },
          });
        }
        beerpsisongs.add({
          "id": int.parse(i['meta']['idx']),
          "chunirec_id": i['meta']['id'],
          "title": i['meta']['title'],
          "aliases": [],
          "artist": i['meta']['artist'],
          "genre": i['meta']['genre'],
          "release_date": i['meta']['release'],
          "version": null,
          "jacket_url":
              "https://new.chunithm-net.com/chuni-mobile/html/mobile/img/${i['meta']['img']}.jpg",
          "duration": null,
          "bpm": {
            "min": i['meta']['bpm'],
            "max": i['meta']['bpm'],
            "mode": i['meta']['bpm'],
          },
          "availability": {"intl": false, "jp": true},
          "charts": chartsList,
        });
      }
    }
    for (var i in chunithmrecord) {
      if (!intlidList.contains(int.parse(i['idx']))) {
        for (var j in beerpsisongs) {
          if (j['id'] == int.parse(i['idx'])) {
            j['version'] = i['version'];
          }
        }
      }
    }
    await LocalDB.Post('zxzrSongsData', {"zxzrsongs": beerpsisongs});

    log('最新最热歌曲完成');
  }

  Future<void> writeNearcadeAllShopAndNearcadeGames() async {
    int page = 1;
    List shopsList = [];
    bool hasNext = true;
    while (hasNext) {
      final rawJson = await requestNearcadeAllShop(page: page); // 请求当前页
      final result = await jsonDecode(rawJson) as Map<String, dynamic>;

      if (result.containsKey('shops')) {
        shopsList.addAll(result['shops']);
      }
      hasNext = result['hasNextPage'];
      log('有下一页');
      page++;
    }
    Map<String, dynamic> gameList = {};
    for (var i in shopsList) {
      for (var j in i['games']) {
        gameList['${j['titleId']}'] = '${j['name']}';
      }
    }
    await LocalDB.Post('NearcadeAllShop', {"NearcadeAllShopData": shopsList});
    log('Nearcade店铺完成');
    await LocalDB.Post('NearcadeGamesData', gameList);
    log('Nearcade游戏完成');
  }

  Future<void> writeSegaCharaData() async {
    String result = await requestSegaCharaData();
    await LocalDB.Post('SegaCharaData', {"SegaCharaData": jsonDecode(result)});
    log('Sega角色完成');
  }

  Future<void> writeConfig(Map<String, dynamic> config) async {
    await LocalDB.Post('Config', config);
  }

  Future<void> writeLatestVersion() async {
    String result = await requestLatestVersion(
      SongDataStore.instance.backendUrl,
    );
    await LocalDB.Post('LatestVersion', jsonDecode(result));
    log('最新版本号获取完成');
  }

  Future<void> writePlayerB50Data() async {
    String result = await requestB50();
    await LocalDB.Post('PlayerB50Data', jsonDecode(result));
    log('B50完成');
  }

  Future<void> writePlayerInfoData() async {
    String result = await requestPlayerInfo();
    await LocalDB.Post('PlayerInfoData', jsonDecode(result));
    log('玩家信息完成');
  }

  Future<void> writePlayerRatingTrendData() async {
    String result = await requestTrend();
    await LocalDB.Post('PlayerRatingTrendData', jsonDecode(result));
    log('Rating趋势完成');
  }

  Future<void> writePlayerAllScoreData() async {
    String result = await requestPlayerAllScore();
    await LocalDB.Post('PlayerAllScoreData', jsonDecode(result));
    log('所有成绩完成');
  }

  Future<void> writeFavoriteSongs(Map<String, dynamic> favorite) async {
    await LocalDB.Post('FavoriteSongs', favorite);
  }

  Future<void> writeRandomMusicHistory(List history) async {
    await LocalDB.Post('RandomMusicHistory', {"randomMusicHistory": history});
  }

  Future<void> writeB50History(Map<String, dynamic> history) async {
    await LocalDB.Post('B50History', history);
  }

  Future<void> writePlayerProfile(Map<String, dynamic> playerProfile) async {
    await LocalDB.Post('PlayerProfile', playerProfile);
  }

}

class ReadData {
  ReadData._();

  static Future<ReadData> create() async {
    return ReadData._();
  }

  Future<Map<String, dynamic>> readLinkedVerseData() async {
    final result = await LocalDB.GetById('LinkedVerseData');
    final model = result.getOrDefault(null);
    return model?.data ?? {};
  }

  Future<Map<String, dynamic>> readPlateData() async {
    final result = await LocalDB.GetById('PlatesData');
    final model = result.getOrDefault(null);
    return model?.data ?? {};
  }

  Future<Map<String, dynamic>> readIconsData() async {
    final result = await LocalDB.GetById('IconsData');
    final model = result.getOrDefault(null);
    return model?.data ?? {};
  }

  Future<Map<String, dynamic>> readTrophiesData() async {
    final result = await LocalDB.GetById('TrophiesData');
    final model = result.getOrDefault(null);
    return model?.data ?? {};
  }

  Future<Map<String, dynamic>> readCharactersData() async {
    final result = await LocalDB.GetById('CharactersData');
    final model = result.getOrDefault(null);
    return model?.data ?? {};
  }

  Future<Map<String, dynamic>> readSongsData() async {
    final result = await LocalDB.GetById('SongsData');
    final model = result.getOrDefault(null);
    return model?.data ?? {};
  }

  Future<List> readWahlapLobbyData() async {
    final result = await LocalDB.GetById('WahlapLobbyData');
    final model = result.getOrDefault(null);
    return List.from(normalizeJson(model?.data['WahlapLobbyData']) ?? []);
  }

  Future<Map<String, dynamic>> readAliasData() async {
    final result = await LocalDB.GetById('AliasData');
    final model = result.getOrDefault(null);
    return model?.data ?? {};
  }

  Future<List> readzxzrSongsData() async {
    final result = await LocalDB.GetById('zxzrSongsData');
    final model = result.getOrDefault(null);
    return List.from(normalizeJson(model?.data['zxzrsongs']) ?? []);
  }

  Future<List> readNearcadeAllShop() async {
    final result = await LocalDB.GetById('NearcadeAllShop');
    final model = result.getOrDefault(null);
    return List.from(normalizeJson(model?.data['NearcadeAllShopData']) ?? []);
  }

  Future<Map<String, dynamic>> readNearcadeGamesMapData() async {
    final result = await LocalDB.GetById('NearcadeGamesData');
    final model = result.getOrDefault(null);
    return Map<String, dynamic>.from(normalizeJson(model?.data) ?? {});
  }

  Future<List> readSegaCharaData() async {
    final result = await LocalDB.GetById('SegaCharaData');
    final model = result.getOrDefault(null);
    return List.from(normalizeJson(model?.data['SegaCharaData']) ?? []);
  }

  Future<Map<String, dynamic>> readConfig() async {
    final result = await LocalDB.GetById('Config');
    final model = result.getOrDefault(null);
    // print(model?.data);
    return model?.data ?? {};
  }

  Future<Map<String, dynamic>> readLatestVersion() async {
    final result = await LocalDB.GetById('LatestVersion');
    final model = result.getOrDefault(null);
    return model?.data ?? {};
  }

  Future<Map<String, dynamic>> readPlayerB50Data() async {
    final result = await LocalDB.GetById('PlayerB50Data');
    final model = result.getOrDefault(null);
    return Map<String, dynamic>.from(normalizeJson(model?.data['data']) ?? {});
  }

  Future<Map<String, dynamic>> readPlayerInfoData() async {
    final result = await LocalDB.GetById('PlayerInfoData');
    final model = result.getOrDefault(null);
    return Map<String, dynamic>.from(normalizeJson(model?.data['data']) ?? {});
  }

  Future<List> readPlayerRatingTrendData() async {
    final result = await LocalDB.GetById('PlayerRatingTrendData');
    final model = result.getOrDefault(null);
    // print(model?.data['data']);
    return List.from(normalizeJson(model?.data['data']) ?? []);
  }

  Future<List> readPlayerAllScoreData() async {
    final result = await LocalDB.GetById('PlayerAllScoreData');
    final model = result.getOrDefault(null);
    return List.from(normalizeJson(model?.data['data']) ?? []);
  }

  Future<Map<String, dynamic>> readFavoriteSongs() async {
    final result = await LocalDB.GetById('FavoriteSongs');
    final model = result.getOrDefault(null);
    return Map<String, dynamic>.from(normalizeJson(model?.data) ?? {});
  }

  Future<List> readRandomMusicHistory() async {
    final result = await LocalDB.GetById('RandomMusicHistory');
    final model = result.getOrDefault(null);
    return List.from(normalizeJson(model?.data['RandomMusicHistory']) ?? []);
  }

  Future<Map<String, dynamic>> readB50History() async {
    final result = await LocalDB.GetById('B50History');
    final model = result.getOrDefault(null);
    return Map<String, dynamic>.from(normalizeJson(model?.data) ?? {});
  }

  Future<Map<String, dynamic>> readPlayerProfile() async {
    final result = await LocalDB.GetById('PlayerProfile');
    final model = result.getOrDefault(null);
    return Map<String, dynamic>.from(normalizeJson(model?.data) ?? {});
  }

  Future<List> readCourseData() async {
    final result = await LocalDB.GetById('course');
    final model = result.getOrDefault(null);
    return List.from(normalizeJson(model?.data['courses']) ?? []);
  }
}

class SongDataStore {
  SongDataStore._();
  static final SongDataStore instance = SongDataStore._();

  Map<String, dynamic> songsData = {};
  Map<String, dynamic> aliasData = {};
  Map<String, dynamic> playerInfoData = {};
  Map<String, dynamic> playerB50Data = {};
  List playerRatingTrendData = [];
  List playerAllScore = [];
  Map<String, dynamic> collectionTrophies = {};
  Map<String, dynamic> collectionCharacters = {};
  Map<String, dynamic> collectionPlate = {};
  Map<String, dynamic> collectionIcons = {};
  Map<String, dynamic> latestVersion = {};
  Map<String, dynamic> weekData = {};
  Map<String, dynamic> monthData = {};
  Map<String, dynamic> historicalVersion = {
    "中二节奏NEW!!": 20000,
    "中二节奏2024": 20500,
    "中二节奏2025": 22000,
    "中二节奏2026": 23000,
    "中二节奏2027": 24000,
  };

  List zxzrSongsData = [];
  List segaCharacters = [];
  bool loaded = false;
  String backendUrl = "chusearchsong.devintom.top";

  Future<void> loadAll(BuildContext context) async {
    final read = await ReadData.create();

    Future<void> safeLoad(String name, Future<void> Function() loader) async {
      try {
        await loader();
      } catch (e, stack) {
        log('加载 $name 失败: $e\n$stack');
        if (!context.mounted) return;
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            scrollable: true,
            title: Text('加载部分数据出错'),
            content: Text('加载 $name 失败: $e\n$stack'),
          ),
        );
      }
    }

    await Future.wait([
      safeLoad('songsData', () async {
        songsData = Map<String, dynamic>.from(
          normalizeJson(await read.readSongsData()),
        );
      }),
      safeLoad('aliasData', () async {
        aliasData = Map<String, dynamic>.from(
          normalizeJson(await read.readAliasData()),
        );
      }),
      safeLoad('zxzrSongsData', () async {
        zxzrSongsData = List.from(
          normalizeJson(await read.readzxzrSongsData()),
        );
      }),
      safeLoad('playerAllScore', () async {
        playerAllScore = List.from(
          normalizeJson(await read.readPlayerAllScoreData()),
        );
      }),
      safeLoad('collectionTrophies', () async {
        collectionTrophies = Map<String, dynamic>.from(
          normalizeJson(await read.readTrophiesData()),
        );
      }),
      safeLoad('collectionCharacters', () async {
        collectionCharacters = Map<String, dynamic>.from(
          normalizeJson(await read.readCharactersData()),
        );
      }),
      safeLoad('collectionPlate', () async {
        collectionPlate = Map<String, dynamic>.from(
          normalizeJson(await read.readPlateData()),
        );
      }),
      safeLoad('collectionIcons', () async {
        collectionIcons = Map<String, dynamic>.from(
          normalizeJson(await read.readIconsData()),
        );
      }),
      safeLoad('segaCharacters', () async {
        segaCharacters = List.from(
          normalizeJson(await read.readSegaCharaData()),
        );
      }),
      safeLoad('playerInfoData', () async {
        playerInfoData = Map<String, dynamic>.from(
          normalizeJson(await read.readPlayerInfoData()),
        );
      }),
      safeLoad('playerB50Data', () async {
        playerB50Data = Map<String, dynamic>.from(
          normalizeJson(await read.readPlayerB50Data()),
        );
      }),
      safeLoad('latestVersion', () async {
        latestVersion = Map<String, dynamic>.from(
          normalizeJson(await read.readLatestVersion()),
        );
      }),
      safeLoad('playerRatingTrendData', () async {
        playerRatingTrendData = List.from(
          normalizeJson(await read.readPlayerRatingTrendData()),
        );
      }),
      // safeLoad('Config', () async {
      //   backendUrl =
      //       (await read.readConfig())['backendUrl'] ??
      //       "chusearchsong.devintom.top";
      // }),
    ]);

    loaded = true;
  }

  Future<void> loadWeekData() async {
    if (weekData.isNotEmpty || monthData.isNotEmpty) return;
    try {
      weekData = jsonDecode(await requestHotSong('week'))['data'];
    } catch (e, s) {
      log('$e\n$s');
    }
    try {
      monthData = jsonDecode(await requestHotSong('month'))['data'];
    } catch (e, s) {
      log('$e\n$s');
    }
  }
}
