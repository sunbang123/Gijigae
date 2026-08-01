import 'package:shared_preferences/shared_preferences.dart';

import '../domain/app_settings.dart';
import '../domain/settings_repository.dart';

class SharedPreferencesSettingsRepository implements SettingsRepository {
  SharedPreferencesSettingsRepository(this._preferences);

  static const _notificationsEnabledKey = 'settings.notifications_enabled';
  static const _notificationSoundEnabledKey =
      'settings.notification_sound_enabled';
  static const _timerSoundEnabledKey = 'settings.timer_sound_enabled';
  static const _defaultDurationMinutesKey = 'settings.default_duration_minutes';

  final SharedPreferences _preferences;

  @override
  Future<AppSettings> load() async {
    return AppSettings(
      notificationsEnabled:
          _preferences.getBool(_notificationsEnabledKey) ?? false,
      notificationSoundEnabled:
          _preferences.getBool(_notificationSoundEnabledKey) ?? true,
      timerSoundEnabled: _preferences.getBool(_timerSoundEnabledKey) ?? true,
      defaultDurationMinutes:
          _preferences.getInt(_defaultDurationMinutesKey) ?? 3,
    );
  }

  @override
  Future<void> save(AppSettings settings) async {
    await Future.wait([
      _preferences.setBool(
        _notificationsEnabledKey,
        settings.notificationsEnabled,
      ),
      _preferences.setBool(
        _notificationSoundEnabledKey,
        settings.notificationSoundEnabled,
      ),
      _preferences.setBool(_timerSoundEnabledKey, settings.timerSoundEnabled),
      _preferences.setInt(
        _defaultDurationMinutesKey,
        settings.defaultDurationMinutes,
      ),
    ]);
  }

  @override
  Future<void> reset() async {
    await Future.wait([
      _preferences.remove(_notificationsEnabledKey),
      _preferences.remove(_notificationSoundEnabledKey),
      _preferences.remove(_timerSoundEnabledKey),
      _preferences.remove(_defaultDurationMinutesKey),
    ]);
  }
}
