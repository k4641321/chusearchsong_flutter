import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:chusearchsong_flutter/pages/homepages/toolspage.dart';

void main() {
  testWidgets('工具页可以按名称筛选', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: ToolPage()));

    expect(find.text('单曲Rating计算器'), findsOneWidget);
    expect(find.text('随机歌曲'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '随机');
    await tester.pumpAndSettle();

    expect(find.text('随机歌曲'), findsOneWidget);
    expect(find.text('单曲Rating计算器'), findsNothing);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('没有找到相关工具'), findsOneWidget);
  });

  testWidgets('侧边栏分类可以筛选工具列表', (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const MaterialApp(home: ToolPage()));
    await tester.pumpAndSettle();

    Finder drawerText(String text) => find.descendant(
      of: find.byKey(const Key('toolsSidebar')),
      matching: find.text(text),
    );

    expect(drawerText('全部'), findsOneWidget);
    expect(find.text('等级划分与判定'), findsOneWidget);
    expect(find.text('随机歌曲'), findsOneWidget);

    await tester.tap(drawerText('信息'));
    await tester.pumpAndSettle();
    expect(find.text('等级划分与判定'), findsOneWidget);
    expect(find.text('随机歌曲'), findsNothing);

    await tester.tap(drawerText('工具'));
    await tester.pumpAndSettle();
    expect(find.text('等级划分与判定'), findsNothing);
    expect(find.text('随机歌曲'), findsOneWidget);

    await tester.tap(drawerText('其他'));
    await tester.pumpAndSettle();
    expect(find.text('图片生成'), findsOneWidget);
    expect(find.text('随机歌曲'), findsNothing);

    await tester.tap(drawerText('全部'));
    await tester.pumpAndSettle();
    expect(find.text('图片生成'), findsOneWidget);
    expect(find.text('随机歌曲'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('分类与搜索名称可以叠加筛选', (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const MaterialApp(home: ToolPage()));
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('toolsSidebar')),
        matching: find.text('信息'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '随机');
    await tester.pumpAndSettle();
    expect(find.text('没有找到相关工具'), findsOneWidget);
  });
}
