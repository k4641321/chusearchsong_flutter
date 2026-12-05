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
}
