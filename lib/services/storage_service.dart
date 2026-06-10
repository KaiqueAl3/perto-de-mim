import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/check_in.dart';
import '../models/track.dart';

/// Persistência local com shared_preferences: onboarding, check-ins e trajetos.
class StorageService {
  static const _kOnboarding = 'onboarding_done';
  static const _kCheckIns = 'check_ins';
  static const _kTracks = 'tracks';

  final SharedPreferences _prefs;
  StorageService(this._prefs);

  static Future<StorageService> create() async {
    final prefs = await SharedPreferences.getInstance();
    return StorageService(prefs);
  }

  // ── Onboarding ─────────────────────────────────────────────────────────────
  bool get onboardingDone => _prefs.getBool(_kOnboarding) ?? false;
  Future<void> setOnboardingDone() => _prefs.setBool(_kOnboarding, true);

  // ── Check-ins ────────────────────────────────────────────────────────────
  List<CheckIn> loadCheckIns() {
    final raw = _prefs.getStringList(_kCheckIns) ?? [];
    return raw
        .map((s) {
          try {
            return CheckIn.fromJson(jsonDecode(s) as Map<String, dynamic>);
          } catch (_) {
            return null;
          }
        })
        .whereType<CheckIn>()
        .toList();
  }

  Future<void> saveCheckIns(List<CheckIn> items) {
    final raw = items.map((c) => jsonEncode(c.toJson())).toList();
    return _prefs.setStringList(_kCheckIns, raw);
  }

  // ── Trajetos ─────────────────────────────────────────────────────────────
  List<Track> loadTracks() {
    final raw = _prefs.getStringList(_kTracks) ?? [];
    return raw
        .map((s) {
          try {
            return Track.fromJson(jsonDecode(s) as Map<String, dynamic>);
          } catch (_) {
            return null;
          }
        })
        .whereType<Track>()
        .toList();
  }

  Future<void> saveTracks(List<Track> items) {
    final raw = items.map((t) => jsonEncode(t.toJson())).toList();
    return _prefs.setStringList(_kTracks, raw);
  }
}
