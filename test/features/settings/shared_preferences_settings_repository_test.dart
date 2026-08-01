import 'package:flutter_test/flutter_test.dart';
import 'package:gijigae/features/settings/data/shared_preferences_settings_repository.dart';
import 'package:gijigae/features/settings/domain/app_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('기본 설정을 제공하고 저장된 값을 다시 불러온다', () async {
    final preferences = await SharedPreferences.getInstance();
    final repository = SharedPreferencesSettingsRepository(preferences);

    expect(await repository.load(), const AppSettings());

    const changed = AppSettings(
      notificationsEnabled: true,
      notificationSoundEnabled: false,
      timerSoundEnabled: false,
      defaultDurationMinutes: 5,
    );
    await repository.save(changed);

    expect(await repository.load(), changed);
  });

  test('초기화하면 기본 설정으로 돌아간다', () async {
    final preferences = await SharedPreferences.getInstance();
    final repository = SharedPreferencesSettingsRepository(preferences);
    await repository.save(
      const AppSettings(notificationsEnabled: true, defaultDurationMinutes: 7),
    );

    await repository.reset();

    expect(await repository.load(), const AppSettings());
  });
}
