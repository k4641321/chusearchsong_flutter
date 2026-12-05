import 'package:chusearchsong_flutter/pages/homepages/playeroverviewcard.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(double width, Map<String, dynamic> data) {
  return MaterialApp(
    home: Scaffold(
      body: Center(
        child: SizedBox(
          width: width,
          child: PlayerOverviewCard(playerData: data),
        ),
      ),
    ),
  );
}

void main() {
  final Map<String, dynamic> playerData = {
    'name': '一个非常非常非常长的玩家名字用来测试溢出',
    'rating': 16.1234,
    'level': '270',
    'trophy': {'name': '絆 -kizuna- 非常长的称号', 'color': 'platinum'},
    'character': null,
  };

  for (final double width in <double>[420, 300, 280, 240, 200, 160, 120]) {
    testWidgets('player overview card fits at width $width', (tester) async {
      tester.view.physicalSize = const Size(1000, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_wrap(width, playerData));
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('PLAYER OVERVIEW'), findsOneWidget);
      expect(find.text('一个非常非常非常长的玩家名字用来测试溢出'), findsOneWidget);

      final Size size = tester.getSize(find.byType(PlayerOverviewCard));
      expect(size.width, lessThanOrEqualTo(width));
    });
  }

  testWidgets('player overview card handles empty data', (tester) async {
    await tester.pumpWidget(_wrap(280, <String, dynamic>{}));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('暂无称号'), findsOneWidget);
    expect(find.text('—'), findsWidgets);
  });
}
