import 'dart:convert';
import 'dart:developer';

import 'package:chusearchsong_flutter/function/request.dart';
import 'package:chusearchsong_flutter/function/toolsfun/chunithmnewspagefun.dart';
import 'package:flutter/material.dart';

class Chunithmnewspage extends StatefulWidget {
  const Chunithmnewspage({super.key});

  @override
  State<Chunithmnewspage> createState() => _ChunithmnewspageState();
}

class _ChunithmnewspageState extends State<Chunithmnewspage> {
  List<Widget> glchildren = const [];
  List<Widget> jpchildren = const [];
  bool _loading = true;
  String? _error;

  Future<void> init() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final results = await Future.wait([
        requestSeagChunithmNews('gl'),
        requestSeagChunithmNews('jp'),
      ]);
      final glchildrenTemp = buildChunithmNewsChildren(
        news: jsonDecode(results[0]),
      );
      final jpchildrenTemp = buildChunithmNewsChildren(
        news: jsonDecode(results[1]),
      );
      if (!mounted) return;
      setState(() {
        glchildren = glchildrenTemp;
        jpchildren = jpchildrenTemp;
        _loading = false;
      });
    } catch (e, s) {
      log('$e\n$s');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = '$e';
      });
      if (glchildren.isNotEmpty || jpchildren.isNotEmpty) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('刷新失败：$e')));
      }
    }
  }

  @override
  void initState() {
    super.initState();
    init();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('更新日志'),
        centerTitle: false,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: _CircleIconButton(
              icon: Icons.refresh_rounded,
              tooltip: '刷新',
              onTap: _loading ? null : init,
            ),
          ),
        ],
      ),
      body: DefaultTabController(
        length: 2,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
              child: _buildTabBar(cs),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _buildTabPage(cs, glchildren, '暂无国际服更新'),
                  _buildTabPage(cs, jpchildren, '暂无日服更新'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabBar(ColorScheme cs) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withAlpha(110),
        borderRadius: BorderRadius.circular(14),
      ),
      child: TabBar(
        dividerColor: Colors.transparent,
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: BoxDecoration(
          color: cs.surface,
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: cs.shadow.withAlpha(18),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        labelColor: cs.primary,
        unselectedLabelColor: cs.onSurfaceVariant,
        labelStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        unselectedLabelStyle: const TextStyle(fontSize: 14),
        splashBorderRadius: BorderRadius.circular(10),
        tabs: const [
          Tab(height: 38, text: '国际服'),
          Tab(height: 38, text: '日服'),
        ],
      ),
    );
  }

  Widget _buildTabPage(ColorScheme cs, List<Widget> items, String emptyText) {
    // 已有数据时刷新保留列表，仅首屏加载显示骨架屏。
    if (items.isEmpty) {
      if (_loading) return _buildSkeleton(cs);
      if (_error != null) return _buildErrorState(cs);
    }

    return RefreshIndicator(
      onRefresh: init,
      child: items.isEmpty
          ? _buildCenteredView(
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.inbox_rounded,
                    size: 42,
                    color: cs.onSurfaceVariant.withAlpha(110),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    emptyText,
                    style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            )
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(top: 4, bottom: 24),
                  itemCount: items.length,
                  itemBuilder: (context, index) => items[index],
                ),
              ),
            ),
    );
  }

  Widget _buildErrorState(ColorScheme cs) {
    return _buildCenteredView(
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_rounded, size: 42, color: cs.error),
            const SizedBox(height: 12),
            Text(
              '获取更新日志失败',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: cs.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _error ?? '',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: 14),
            FilledButton.tonalIcon(
              onPressed: init,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('重试'),
            ),
          ],
        ),
      ),
    );
  }

  /// 可下拉刷新的居中占位视图。
  Widget _buildCenteredView(Widget child) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(child: child),
          ),
        );
      },
    );
  }

  Widget _buildSkeleton(ColorScheme cs) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView.builder(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.only(top: 4, bottom: 24),
          itemCount: 5,
          itemBuilder: (context, index) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 5, 16, 5),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSkeletonBox(cs, width: 104, height: 78, radius: 12),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildSkeletonBox(
                            cs,
                            width: double.infinity,
                            height: 14,
                          ),
                          const SizedBox(height: 8),
                          _buildSkeletonBox(cs, width: 170, height: 11),
                          const SizedBox(height: 16),
                          _buildSkeletonBox(cs, width: 84, height: 10),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildSkeletonBox(
    ColorScheme cs, {
    required double width,
    required double height,
    double radius = 6,
  }) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: cs.onSurface.withAlpha(14),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: Opacity(
        opacity: onTap == null ? 0.45 : 1,
        child: Material(
          color: cs.primary.withAlpha(22),
          borderRadius: BorderRadius.circular(12),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(9),
              child: Icon(icon, size: 20, color: cs.primary),
            ),
          ),
        ),
      ),
    );
  }
}
