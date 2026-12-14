import 'dart:async';
import 'dart:developer';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:html/parser.dart';
import 'package:wahlap_proxy/wahlap_proxy.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class Updatescorepage extends StatefulWidget {
  const Updatescorepage({super.key});

  @override
  State<Updatescorepage> createState() => _UpdatescorepageState();
}

class _UpdatescorepageState extends State<Updatescorepage> {
  bool onProxy = false;
  String authUrl = '';
  Map<String, dynamic> scores = {};
  StreamSubscription? _sub;

  Future<void> init() async {
    // wahlapClient = WahlapClient();
  }

  @override
  void initState() {
    super.initState();
    _sub = WahlapProxy.events.listen((event) {
      switch (event['type']) {
        case 'authUrl': // 捕获到带 token 的授权链接
          authUrl = event['data'] as String;
          break;
        case 'status': // running / stopped
          break;
        case 'log': // 运行日志
          break;
      }
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) {
      return Scaffold(
        appBar: AppBar(title: Text('更新成绩')),
        body: Column(
          children: [
            Text("第一步，开启代理", style: TextStyle(fontSize: 20)),
            _buildSwitchItem(
              icon: Icons.no_sim,
              title: "启动代理",
              subtitle: "",
              value: onProxy,
              onChanged: (value) async {
                setState(() {
                  onProxy = value;
                });
                if (value) {
                  final granted = await WahlapProxy.prepareProxy();
                  if (granted) {
                    await WahlapProxy.startProxy();
                  }
                } else {
                  await WahlapProxy.stopProxy();
                }
              },
              isFirst: true,
              isLast: true,
            ),
            Text(
              "第二步，复制链接，到微信里打开\n(发送到任意聊天窗口后点击)",
              style: TextStyle(fontSize: 20),
            ),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () async {
                      try {
                        Clipboard.setData(
                          ClipboardData(
                            text: await WahlapProxy.getHookUrl('chunithm'),
                          ),
                        );
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(SnackBar(content: Text('复制成功，请前往微信访问')));
                      } catch (e, s) {
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(SnackBar(content: Text('错误$e\n$s')));
                      }
                    },
                    child: Text('点击复制'),
                  ),
                ),
                Expanded(
                  child: TextButton(onPressed: () {}, child: Text('一步到位')),
                ),
              ],
            ),
            Text("第三步，点击抓取成绩", style: TextStyle(fontSize: 20)),
            TextButton(
              onPressed: () async {
                try {
                  scores = await WahlapProxy.fetchChunithmScores(authUrl);
                } catch (e, s) {
                  log('$e\n$s');
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text('$e\n$s')));
                }
                log('$scores');
              },
              child: Text('点我抓取成绩'),
            ),
            Text("第四步，上传到落雪", style: TextStyle(fontSize: 20)),
            TextButton(
              onPressed: () async {
                try {
                  log('开始抓取');
                  // scores = await WahlapProxy.fetchChunithmScores(authUrl);
                  // for (var i in scores['basic']){

                  // }
                  final document = parse(scores['advanced']);
                  final musics = document.querySelectorAll('.musiclist_box');
                  for (final m in musics) {
                    final name = m.querySelector('.music_title')?.text.trim();
                    final idx = m
                        .querySelector('input[name="idx"]')
                        ?.attributes['value'];
                    final diff = m
                        .querySelector('input[name="diff"]')
                        ?.attributes['value'];
                    final score = m
                        .querySelector('.play_musicdata_highscore')
                        ?.text;
                    if (name == "I Wanna") {
                      final rankhtml = m.querySelector(".play_musicdata_icon");
                      if (rankhtml != null &&
                          rankhtml.querySelector('img')?.attributes['src'] ==
                              "https://chunithm.wahlap.com/mobile/images/icon_clear.png") {
                        print('rank');
                      }
                      print('$name | idx=$idx | diff=$diff | score=$score');
                    }
                  }
                  // log('$scores');
                  // File(
                  //   "D:/vscode/chusearchsong_flutter/scores.html",
                  // ).writeAsString(scores.toString());
                } catch (e) {
                  log('$e');
                }
              },
              child: Text('点我上传到落雪'),
            ),
          ],
        ),
      );
    } else {
      return Scaffold(
        appBar: AppBar(title: Text('更新成绩')),
        body: Column(children: [Text('当前平台暂时不支持，目前仅支持安卓和Windows')]),
      );
    }
  }

  Widget _buildSwitchItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    required bool isFirst,
    required bool isLast,
  }) {
    final borderRadius = BorderRadius.vertical(
      top: isFirst ? const Radius.circular(15) : Radius.zero,
      bottom: isLast ? const Radius.circular(15) : Radius.zero,
    );

    return Material(
      color: Theme.of(context).colorScheme.primaryContainer.withAlpha(120),
      borderRadius: borderRadius,
      child: Padding(
        padding: const EdgeInsets.only(left: 16, right: 8),
        child: SwitchListTile(
          contentPadding: EdgeInsets.zero,
          secondary: Icon(icon, size: 28),
          title: Text(title, style: const TextStyle(fontSize: 16)),
          subtitle: Text(
            subtitle,
            style: TextStyle(
              fontSize: 13,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          value: value,
          onChanged: onChanged,
        ),
      ),
    );
  }
}
