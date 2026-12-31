import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PreferencesService {
  PreferencesService(this._prefs);

  final SharedPreferences _prefs;

  static const _themeModeKey = 'theme_mode';
  static const _defaultLoanDaysKey = 'default_loan_days';
  static const _lastBackupAtKey = 'last_backup_at';
  static const _showMarkerLabelsKey = 'show_marker_labels';

  ThemeMode get themeMode {
    final value = _prefs.getString(_themeModeKey);
    switch (value) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final value = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await _prefs.setString(_themeModeKey, value);
  }

  int get defaultLoanDays => (_prefs.getInt(_defaultLoanDaysKey) ?? 7).clamp(1, 365);

  Future<void> setDefaultLoanDays(int days) async {
    await _prefs.setInt(_defaultLoanDaysKey, days.clamp(1, 365));
  }

  DateTime? get lastBackupAt {
    final raw = _prefs.getString(_lastBackupAtKey);
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  Future<void> setLastBackupAt(DateTime dt) async {
    await _prefs.setString(_lastBackupAtKey, dt.toIso8601String());
  }

  bool get showMarkerLabels => _prefs.getBool(_showMarkerLabelsKey) ?? true;

  Future<void> setShowMarkerLabels(bool show) async {
    await _prefs.setBool(_showMarkerLabelsKey, show);
  }
}
