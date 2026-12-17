import 'dart:developer';

import 'package:chusearchsong_flutter/function/writeandreadfun.dart';
import 'package:html/parser.dart';

Map<String, dynamic> rankContrast = {
  "13": "sssp",
  "12": "sss",
  "11": "ssp",
  "10": "ss",
  "9": "sp",
  "8": "s",
  "7": "aaa",
  "6": "aa",
  "5": "a",
  "4": "bbb",
  "3": "bb",
  "2": "b",
  "1": "c",
  "0": "d",
};

Map<String, dynamic> fullcomboContrast = {
  "alljusticecritical": "alljusticecritical",
  "alljustice": "alljustice",
  "fullcombo": "fullcombo",
};

Map<String, dynamic> fullchainContrast = {
  "fullchain": "fullchain",
  "fullchain2": "fullchain2",
};

Map<String, dynamic> clearContrast = {
  "catastrophy": "catastrophy",
  "absolute": "absolute",
  "brave": "brave",
  "hard": "hard",
  "clear": "clear",
  "failed": "failed",
};

List parseScore({required Map<String, dynamic> scores}) {
  log('开始解析成绩');
  final updateScoresTmp = <Map<String, dynamic>>[];
  for (var i in scores.keys) {
    //单独处理一下世界末日，有点特殊
    if (i == "worldsEnd") continue;
    final html = scores[i] as String?;
    if (html == null || html.isEmpty) {
      log('$i 难度为空');
      continue;
    }

    final document = parse(html);
    final musics = document.querySelectorAll('.musiclist_box');
    for (final m in musics) {
      final score = m
          .querySelector('.play_musicdata_highscore')
          ?.text
          .trim()
          .replaceAll(' ', '')
          .replaceAll('分数：', '')
          .replaceAll(',', '');
      if (score == null) continue;
      final idx = m.querySelector('input[name="idx"]')?.attributes['value'];
      final diff = m.querySelector('input[name="diff"]')?.attributes['value'];

      final rankHtml = m.querySelector('.play_musicdata_icon');
      String? fullcombo;
      String? fullchain;
      String clearType = 'failed';
      if (rankHtml != null) {
        for (final img in rankHtml.querySelectorAll('img')) {
          final src = img.attributes['src'];
          if (src == null) continue;
          final imageName = src
              .split('/')
              .last
              .replaceFirst('icon_', '')
              .replaceFirst('.png', '');

          final statusKey = imageName
              .replaceFirst('icon_', '')
              .replaceFirst('.png', '');
          final combo = fullcomboContrast[statusKey];
          if (combo != null) fullcombo = combo.toString();

          final chain = fullchainContrast[statusKey];
          if (chain != null) fullchain = chain.toString();

          final clear = clearContrast[statusKey];
          if (clear != null) clearType = clear.toString();
        }
      }
      updateScoresTmp.add({
        "id": idx != null ? int.tryParse(idx) : null,
        "level_index": diff != null ? int.tryParse(diff) : null,
        "score": int.tryParse(score),
        "clear": clearType,
        "full_combo": fullcombo,
        "full_chain": fullchain,
      });
    }
  }
  final worldEndHtml = scores['worldsEnd'] as String?;
  if (worldEndHtml != null && worldEndHtml.isNotEmpty) {
    final doucment = parse(worldEndHtml);
    final musics = doucment.querySelectorAll('form');
    for (var m in musics) {
      final score = m
          .querySelector('.play_musicdata_highscore')
          ?.text
          .trim()
          .replaceAll(' ', '')
          .replaceAll('分数：', '')
          .replaceAll(',', '');
      if (score == null) continue;
      final idx = m.querySelector('input[name="idx"]')?.attributes['value'];
      final rankHtml = m.querySelector('.play_musicdata_icon');
      String? fullcombo;
      String? fullchain;
      String clearType = 'failed';
      if (rankHtml != null) {
        for (final img in rankHtml.querySelectorAll('img')) {
          final src = img.attributes['src'];
          if (src == null) continue;
          final imageName = src
              .split('/')
              .last
              .replaceFirst('icon_', '')
              .replaceFirst('.png', '');

          final statusKey = imageName
              .replaceFirst('icon_', '')
              .replaceFirst('.png', '');
          final combo = fullcomboContrast[statusKey];
          if (combo != null) fullcombo = combo.toString();

          final chain = fullchainContrast[statusKey];
          if (chain != null) fullchain = chain.toString();

          final clear = clearContrast[statusKey];
          if (clear != null) clearType = clear.toString();
        }
      }
      updateScoresTmp.add({
        "id": idx != null ? int.tryParse(idx) : null,
        "level_index": 5,
        "score": int.tryParse(score),
        "clear": clearType,
        "full_combo": fullcombo,
        "full_chain": fullchain,
      });
    }
  }
  log('解析到 ${updateScoresTmp.length} 条成绩');
  //做成绩校验
  List<Map<String, dynamic>> updateScores = <Map<String, dynamic>>[];
  Map<String, dynamic> songsData = SongDataStore.instance.songsData;
  for (var i in updateScoresTmp) {
    bool effective = false;
    for (var j in songsData['songs']) {
      //id校验
      if (j['id'] == i['id']) {
        //难度校验
        for (var k in j['difficulties']) {
          if (k['difficulty'] == i['level_index']) {
            //成绩校验
            if (i['score'].runtimeType == int) {
              //通关状态校验
              if (clearContrast[i['clear']] != null) {
                effective = true;
              }
            }
            break;
          }
        }
        break;
      }
    }
    if (effective) {
      updateScores.add(i);
    }
  }
  log('校验有效成绩 ${updateScores.length} 条');
  return updateScores;
}
