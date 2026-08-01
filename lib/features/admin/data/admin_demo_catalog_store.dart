import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/admin_stretch_draft.dart';

abstract interface class AdminDemoCatalogStore {
  String get catalogPath;

  Future<void> upsert(AdminStretchDraft draft);

  Future<List<AdminStretchDraft>> list();
}

class SharedPreferencesAdminDemoCatalogStore implements AdminDemoCatalogStore {
  SharedPreferencesAdminDemoCatalogStore(this._preferences);

  static const storageKey = 'admin.demo_catalog.v1';

  final SharedPreferences _preferences;

  @override
  String get catalogPath => 'local://admin/demo-catalog.v1';

  @override
  Future<List<AdminStretchDraft>> list() async {
    final encoded = _preferences.getString(storageKey);
    if (encoded == null) return const [];
    try {
      final decoded = jsonDecode(encoded);
      if (decoded is! List) return const [];
      return List<AdminStretchDraft>.unmodifiable(
        decoded.map((item) {
          if (item is! Map) throw const FormatException();
          return AdminStretchDraft.fromJson(item.cast<String, Object?>());
        }),
      );
    } on FormatException {
      return const [];
    }
  }

  @override
  Future<void> upsert(AdminStretchDraft draft) async {
    final errors = draft.validationErrors();
    if (errors.isNotEmpty) throw FormatException(errors.join(' '));
    final entries = {for (final item in await list()) item.id: item};
    entries[draft.id] = draft;
    final sorted = entries.values.toList()
      ..sort((left, right) => left.id.compareTo(right.id));
    await _preferences.setString(
      storageKey,
      jsonEncode(sorted.map((item) => item.toJson()).toList()),
    );
  }
}

/// Resolves SharedPreferences only when the route starts reading or writing.
/// A new screen instance still observes the same device-local demo catalog.
class LazySharedPreferencesAdminDemoCatalogStore
    implements AdminDemoCatalogStore {
  Future<SharedPreferences>? _preferences;

  @override
  String get catalogPath => 'local://admin/demo-catalog.v1';

  Future<SharedPreferencesAdminDemoCatalogStore> get _store async {
    final preferences = await (_preferences ??=
        SharedPreferences.getInstance());
    return SharedPreferencesAdminDemoCatalogStore(preferences);
  }

  @override
  Future<List<AdminStretchDraft>> list() async {
    return (await _store).list();
  }

  @override
  Future<void> upsert(AdminStretchDraft draft) async {
    await (await _store).upsert(draft);
  }
}

class InMemoryAdminDemoCatalogStore implements AdminDemoCatalogStore {
  final Map<String, AdminStretchDraft> _entries = {};

  @override
  String get catalogPath => 'memory://admin/demo-catalog.v1';

  @override
  Future<List<AdminStretchDraft>> list() async {
    final values = _entries.values.toList()
      ..sort((left, right) => left.id.compareTo(right.id));
    return List.unmodifiable(values);
  }

  @override
  Future<void> upsert(AdminStretchDraft draft) async {
    final errors = draft.validationErrors();
    if (errors.isNotEmpty) throw FormatException(errors.join(' '));
    _entries[draft.id] = draft;
  }
}
