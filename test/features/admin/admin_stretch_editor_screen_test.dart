import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gijigae/features/admin/data/admin_demo_catalog_store.dart';
import 'package:gijigae/features/admin/data/admin_stretch_draft_client.dart';
import 'package:gijigae/features/admin/presentation/admin_stretch_editor_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('operator can generate, preview, and apply a demo stretch', (
    tester,
  ) async {
    final store = InMemoryAdminDemoCatalogStore();
    await tester.pumpWidget(
      MaterialApp(
        home: AdminStretchEditorScreen(
          draftClient: const DemoAdminStretchDraftClient(),
          catalogStore: store,
        ),
      ),
    );

    await tester.enterText(
      find.byKey(const Key('admin-prompt')),
      '오래 앉아 있은 뒤 목을 가볍게 풀기',
    );
    final generateButton = find.byKey(const Key('admin-generate-draft'));
    await tester.ensureVisible(generateButton);
    await tester.tap(generateButton);
    await tester.pumpAndSettle();

    expect(find.text('목 가볍게 풀기'), findsAtLeastNWidgets(1));
    expect(find.textContaining('AI 초안을 만들었습니다'), findsOneWidget);

    final applyButton = find.byKey(const Key('admin-apply-demo'));
    await tester.ensureVisible(applyButton);
    await tester.tap(applyButton);
    await tester.pumpAndSettle();

    expect(await store.list(), hasLength(1));
    expect(find.textContaining('1개 · 사용자용 승인 카탈로그 미게시'), findsOneWidget);
    expect(find.textContaining(store.catalogPath), findsOneWidget);
    expect(find.text('미게시'), findsOneWidget);
    expect(find.textContaining('파일 미검수'), findsOneWidget);
  });

  testWidgets('demo factory shows saved drafts after the screen is reopened', (
    tester,
  ) async {
    await tester.pumpWidget(MaterialApp(home: AdminStretchEditorScreen.demo()));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('admin-prompt')),
      '오래 앉아 있은 뒤 목을 천천히 풀어 주는 동작',
    );
    final generateButton = find.byKey(const Key('admin-generate-draft'));
    await tester.ensureVisible(generateButton);
    await tester.tap(generateButton);
    await tester.pumpAndSettle();
    final applyButton = find.byKey(const Key('admin-apply-demo'));
    await tester.ensureVisible(applyButton);
    await tester.tap(applyButton);
    await tester.pumpAndSettle();

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(MaterialApp(home: AdminStretchEditorScreen.demo()));
    await tester.pumpAndSettle();

    expect(find.text('목 가볍게 풀기'), findsOneWidget);
    expect(find.text('미게시'), findsOneWidget);
    expect(find.textContaining('사용자용 승인 카탈로그와는 분리'), findsOneWidget);
  });

  testWidgets('prompt shorter than the server minimum is rejected', (
    tester,
  ) async {
    await tester.pumpWidget(MaterialApp(home: AdminStretchEditorScreen.demo()));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('admin-prompt')), '짧은 요청');
    final generateButton = find.byKey(const Key('admin-generate-draft'));
    await tester.ensureVisible(generateButton);
    await tester.tap(generateButton);
    await tester.pump();

    expect(find.text('초안 요청은 10~500자로 입력해야 합니다.'), findsOneWidget);
  });
}
