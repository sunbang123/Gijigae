import 'package:flutter_test/flutter_test.dart';
import 'package:gijigae/features/admin/data/admin_demo_catalog_store.dart';
import 'package:gijigae/features/admin/data/admin_stretch_draft_client.dart';
import 'package:gijigae/features/admin/domain/admin_stretch_draft.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('local demo catalog persists and replaces a draft by id', () async {
    final preferences = await SharedPreferences.getInstance();
    final store = SharedPreferencesAdminDemoCatalogStore(preferences);
    final draft = await const DemoAdminStretchDraftClient().generate(
      const AdminStretchDraftRequest(
        prompt: '오래 앉은 뒤 발목 가동성을 풀어 주는 동작',
        bodyPart: '발목',
        posture: 'seated',
        targetDurationSeconds: 20,
      ),
    );

    await store.upsert(draft);
    await store.upsert(
      AdminStretchDraft.fromJson({...draft.toJson(), 'name': '수정된 발목 동작'}),
    );

    final restored = await store.list();
    expect(store.catalogPath, 'local://admin/demo-catalog.v1');
    expect(restored, hasLength(1));
    expect(restored.single.name, '수정된 발목 동작');
  });

  test('lazy stores share the persisted device-local demo catalog', () async {
    final firstStore = LazySharedPreferencesAdminDemoCatalogStore();
    final draft = await const DemoAdminStretchDraftClient().generate(
      const AdminStretchDraftRequest(
        prompt: '업무를 마친 뒤 손목을 부드럽게 풀어 주는 동작',
        bodyPart: '손목',
        posture: 'seated',
        targetDurationSeconds: 25,
      ),
    );

    await firstStore.upsert(draft);

    final reopenedStore = LazySharedPreferencesAdminDemoCatalogStore();
    expect((await reopenedStore.list()).single.id, draft.id);
    expect(reopenedStore.catalogPath, 'local://admin/demo-catalog.v1');
  });
}
