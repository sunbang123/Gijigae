import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gijigae/app/gijigae_app.dart';

void main() {
  testWidgets('하단 내비게이션으로 핵심 화면을 이동한다', (tester) async {
    await tester.pumpWidget(const GijigaeApp());
    await tester.pumpAndSettle();

    expect(find.text('오늘 몸은 어떤가요?'), findsOneWidget);
    expect(find.widgetWithText(Chip, '손목'), findsOneWidget);
    expect(find.widgetWithText(Chip, '발목'), findsOneWidget);

    await tester.tap(find.widgetWithText(NavigationDestination, '탐색'));
    await tester.pumpAndSettle();
    expect(find.text('프리셋 루틴은 T-010에서 제공됩니다.'), findsOneWidget);

    await tester.tap(find.widgetWithText(NavigationDestination, '기록'));
    await tester.pumpAndSettle();
    expect(find.text('아직 완료한 스트레칭이 없어요.'), findsOneWidget);

    await tester.tap(find.widgetWithText(NavigationDestination, '설정'));
    await tester.pumpAndSettle();
    expect(find.text('알림'), findsOneWidget);
  });
}
