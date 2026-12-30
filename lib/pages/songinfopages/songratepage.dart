import 'package:chusearchsong_flutter/function/songinfofun/songratepagefun.dart';
import 'package:flutter/material.dart';

class Songratepage extends StatefulWidget {
  final int songid;
  final int? index;
  const Songratepage({super.key, required this.songid, this.index});

  @override
  State<Songratepage> createState() => _SongratepageState();
}

class _SongratepageState extends State<Songratepage> {
  Widget? body;

  Future<void> init() async {
    final Widget result = await buildChildren(
      songid: widget.songid,
      index: widget.index,
    );
    if (!mounted) return;
    setState(() {
      body = result;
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
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        centerTitle: true,
        title: const Text(
          'Chunirec鸟率',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              cs.primaryContainer.withValues(alpha: isDark ? 0.35 : 0.55),
              cs.surface.withValues(alpha: 0),
            ],
            stops: const [0, 0.55],
          ),
        ),
        child: SafeArea(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeIn,
            child: body ?? _buildLoading(cs),
          ),
        ),
      ),
    );
  }

  Widget _buildLoading(ColorScheme cs) {
    return Center(
      key: const ValueKey('loading'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 34,
            height: 34,
            child: CircularProgressIndicator(strokeWidth: 3, color: cs.primary),
          ),
          const SizedBox(height: 16),
          Text(
            '正在获取鸟率数据…',
            style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
