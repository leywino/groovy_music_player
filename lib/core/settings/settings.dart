import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum ThemePreference { system, dark, light }

enum ArtworkStyle { rounded, circle, square }

class AppSettings {
  const AppSettings({
    this.theme = ThemePreference.dark,
    this.accentIndex = 0,
    this.artworkStyle = ArtworkStyle.rounded,
    this.reduceMotion = false,
    this.fadeTransitions = true,
    this.replayGain = false,
    this.speed = 1.0,
    this.showRecentlyAdded = true,
    this.showInsights = true,
    this.hasOnboarded = false,
    this.lastImportAt,
    this.excludedFolders = const [],
  });

  final ThemePreference theme;
  final int accentIndex;
  final ArtworkStyle artworkStyle;
  final bool reduceMotion;
  final bool fadeTransitions;
  final bool replayGain;
  final double speed;
  final bool showRecentlyAdded;
  final bool showInsights;
  final bool hasOnboarded;
  final DateTime? lastImportAt;
  final List<String> excludedFolders;

  Map<String, Object?> toJson() => {
    'theme': theme.name,
    'accent': accentIndex,
    'artworkStyle': artworkStyle.name,
    'reduceMotion': reduceMotion,
    'fade': fadeTransitions,
    'replayGain': replayGain,
    'speed': speed,
    'showRecent': showRecentlyAdded,
    'showInsights': showInsights,
    'onboarded': hasOnboarded,
    'lastImport': lastImportAt?.toIso8601String(),
    'excludedFolders': excludedFolders,
  };

  static AppSettings fromJson(Map<String, Object?> map) {
    T enumValue<T extends Enum>(List<T> values, String? name, T fallback) =>
        values.where((v) => v.name == name).firstOrNull ?? fallback;
    return AppSettings(
      theme: enumValue(
        ThemePreference.values,
        map['theme'] as String?,
        ThemePreference.dark,
      ),
      accentIndex: (map['accent'] as num?)?.toInt() ?? 0,
      artworkStyle: enumValue(
        ArtworkStyle.values,
        map['artworkStyle'] as String?,
        ArtworkStyle.rounded,
      ),
      reduceMotion: map['reduceMotion'] as bool? ?? false,
      fadeTransitions: map['fade'] as bool? ?? true,
      replayGain: map['replayGain'] as bool? ?? false,
      speed: (map['speed'] as num?)?.toDouble() ?? 1.0,
      showRecentlyAdded: map['showRecent'] as bool? ?? true,
      showInsights: map['showInsights'] as bool? ?? true,
      hasOnboarded: map['onboarded'] as bool? ?? false,
      lastImportAt: map['lastImport'] == null
          ? null
          : DateTime.tryParse(map['lastImport'] as String),
      excludedFolders:
          (map['excludedFolders'] as List?)?.whereType<String>().toList(
            growable: false,
          ) ??
          const [],
    );
  }

  AppSettings copyWith({
    ThemePreference? theme,
    int? accentIndex,
    ArtworkStyle? artworkStyle,
    bool? reduceMotion,
    bool? fadeTransitions,
    bool? replayGain,
    double? speed,
    bool? showRecentlyAdded,
    bool? showInsights,
    bool? hasOnboarded,
    DateTime? lastImportAt,
    List<String>? excludedFolders,
  }) => AppSettings(
    theme: theme ?? this.theme,
    accentIndex: accentIndex ?? this.accentIndex,
    artworkStyle: artworkStyle ?? this.artworkStyle,
    reduceMotion: reduceMotion ?? this.reduceMotion,
    fadeTransitions: fadeTransitions ?? this.fadeTransitions,
    replayGain: replayGain ?? this.replayGain,
    speed: speed ?? this.speed,
    showRecentlyAdded: showRecentlyAdded ?? this.showRecentlyAdded,
    showInsights: showInsights ?? this.showInsights,
    hasOnboarded: hasOnboarded ?? this.hasOnboarded,
    lastImportAt: lastImportAt ?? this.lastImportAt,
    excludedFolders: excludedFolders ?? this.excludedFolders,
  );
}

class SettingsController extends ChangeNotifier
    implements ValueListenable<AppSettings> {
  SettingsController(this._prefs) : _value = _load(_prefs);

  final SharedPreferences _prefs;
  AppSettings _value;

  @override
  AppSettings get value => _value;

  static const _key = 'settings.v1';

  static AppSettings _load(SharedPreferences prefs) {
    final raw = prefs.getString(_key);
    if (raw == null) return const AppSettings();
    try {
      return AppSettings.fromJson(jsonDecode(raw) as Map<String, Object?>);
    } catch (_) {
      return const AppSettings();
    }
  }

  Future<void> _update(AppSettings next) async {
    _value = next;
    notifyListeners();
    await _prefs.setString(_key, jsonEncode(next.toJson()));
  }

  Future<void> restore(AppSettings next) => _update(
    next.copyWith(hasOnboarded: _value.hasOnboarded || next.hasOnboarded),
  );

  Future<void> setTheme(ThemePreference theme) =>
      _update(_value.copyWith(theme: theme));
  Future<void> setAccent(int index) =>
      _update(_value.copyWith(accentIndex: index));
  Future<void> setArtworkStyle(ArtworkStyle style) =>
      _update(_value.copyWith(artworkStyle: style));
  Future<void> setReduceMotion(bool value) =>
      _update(_value.copyWith(reduceMotion: value));
  Future<void> setFadeTransitions(bool value) =>
      _update(_value.copyWith(fadeTransitions: value));
  Future<void> setReplayGain(bool value) =>
      _update(_value.copyWith(replayGain: value));
  Future<void> setSpeed(double value) => _update(_value.copyWith(speed: value));
  Future<void> setShowRecentlyAdded(bool value) =>
      _update(_value.copyWith(showRecentlyAdded: value));
  Future<void> setShowInsights(bool value) =>
      _update(_value.copyWith(showInsights: value));
  Future<void> completeOnboarding() =>
      _update(_value.copyWith(hasOnboarded: true));
  Future<void> markImported() =>
      _update(_value.copyWith(lastImportAt: DateTime.now()));

  Future<void> excludeFolder(String path) {
    final folder = path.trim();
    if (folder.isEmpty || _value.excludedFolders.contains(folder)) {
      return Future.value();
    }
    return _update(
      _value.copyWith(excludedFolders: [..._value.excludedFolders, folder]),
    );
  }

  Future<void> includeFolder(String path) => _update(
    _value.copyWith(
      excludedFolders: _value.excludedFolders
          .where((folder) => folder != path)
          .toList(growable: false),
    ),
  );
}
