import 'package:flutter/material.dart';

class Chunithmnewspage extends StatefulWidget {
  const Chunithmnewspage({super.key});

  @override
  State<Chunithmnewspage> createState() => _ChunithmnewspageState();
}

class _ChunithmnewspageState extends State<Chunithmnewspage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('更新日志')),
      body: DefaultTabController(
        length: 2,
        child: Column(
          children: [
            TabBar(tabs: [Text('国际服'), Text('日服')]),
            TabBarView(children: []),
          ],
        ),
      ),
    );
  }
}
