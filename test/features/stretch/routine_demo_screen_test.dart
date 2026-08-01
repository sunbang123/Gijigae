import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gijigae/features/stretch/data/stretch_catalog.dart';
import 'package:gijigae/features/stretch/presentation/routine_demo_screen.dart';

import 'stretch_test_catalog.dart';

void main() {
  testWidgets('손목과 발목 조건으로 오프라인 루틴 요약을 만든다', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: RoutineDemoScreen(catalog: buildTestStretchCatalog())),
    );
    await tester.pumpAndSettle();

    expect(find.text('오프라인 데모'), findsOneWidget);
    expect(find.byKey(const ValueKey('body-part-손목')), findsOneWidget);
    expect(find.byKey(const ValueKey('body-part-발목')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('body-part-손목')));
    await tester.tap(find.byKey(const ValueKey('body-part-발목')));
    final generateButton = find.byKey(const ValueKey('generate-local-routine'));
    await tester.scrollUntilVisible(
      generateButton,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(generateButton);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('routine-summary')), findsOneWidget);
    expect(find.text('손목·발목 기지개'), findsOneWidget);
    expect(find.text('9개 동작 · 3분'), findsOneWidget);
    expect(find.text('로컬'), findsOneWidget);
    expect(find.text('앉아서 발목 돌리기'), findsWidgets);
    final summaryTop = tester.getTopLeft(
      find.byKey(const ValueKey('routine-summary')),
    );
    expect(summaryTop.dy, greaterThanOrEqualTo(0));
    expect(summaryTop.dy, lessThan(tester.view.physicalSize.height));
  });

  testWidgets('위험 증상 메모에는 안전 중단 안내를 보여준다', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: RoutineDemoScreen(catalog: buildTestStretchCatalog())),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('condition-memo')),
      '갑자기 가슴 통증이 생기고 숨을 못 쉬겠어요',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    final generateButton = find.byKey(const ValueKey('generate-local-routine'));
    await tester.scrollUntilVisible(
      generateButton,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(generateButton);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('routine-blocked')), findsOneWidget);
    expect(find.text('지금은 스트레칭을 쉬어주세요'), findsOneWidget);
    expect(find.byKey(const ValueKey('routine-summary')), findsNothing);
  });

  testWidgets('빈 injected 카탈로그는 예외 대신 오류 UI를 보여준다', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: RoutineDemoScreen(
          catalog: StretchCatalog(
            catalogId: 'empty',
            schemaVersion: 1,
            licenseId: 'project-owned',
            source: 'test',
            exercises: [],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('스트레칭 데이터를 불러오지 못했어요.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('카탈로그가 교체되면 이전 루틴 결과를 제거한다', (tester) async {
    final original = buildTestStretchCatalog();
    final replacement = StretchCatalog(
      catalogId: 'gijigae-core',
      schemaVersion: 2,
      licenseId: 'project-owned',
      source: 'generated-in-repository',
      exercises: [
        buildTestStretchExercise(
          id: 'replacement',
          name: '교체된 전신 동작',
          bodyPart: '전신',
          posture: 'standing',
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: RoutineDemoForm(catalog: original)),
      ),
    );
    final generateButton = find.byKey(const ValueKey('generate-local-routine'));
    await tester.scrollUntilVisible(
      generateButton,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(generateButton);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('routine-summary')), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: RoutineDemoForm(catalog: replacement)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('routine-summary')), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
