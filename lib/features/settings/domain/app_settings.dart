class AppSettings {
  const AppSettings({
    this.notificationsEnabled = false,
    this.notificationSoundEnabled = true,
    this.timerSoundEnabled = true,
    this.defaultDurationMinutes = 3,
  });

  final bool notificationsEnabled;
  final bool notificationSoundEnabled;
  final bool timerSoundEnabled;
  final int defaultDurationMinutes;

  AppSettings copyWith({
    bool? notificationsEnabled,
    bool? notificationSoundEnabled,
    bool? timerSoundEnabled,
    int? defaultDurationMinutes,
  }) {
    return AppSettings(
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      notificationSoundEnabled:
          notificationSoundEnabled ?? this.notificationSoundEnabled,
      timerSoundEnabled: timerSoundEnabled ?? this.timerSoundEnabled,
      defaultDurationMinutes:
          defaultDurationMinutes ?? this.defaultDurationMinutes,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is AppSettings &&
        other.notificationsEnabled == notificationsEnabled &&
        other.notificationSoundEnabled == notificationSoundEnabled &&
        other.timerSoundEnabled == timerSoundEnabled &&
        other.defaultDurationMinutes == defaultDurationMinutes;
  }

  @override
  int get hashCode => Object.hash(
    notificationsEnabled,
    notificationSoundEnabled,
    timerSoundEnabled,
    defaultDurationMinutes,
  );
}
