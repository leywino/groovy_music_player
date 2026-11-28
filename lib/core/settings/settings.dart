import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum ThemePreference { system, dark, light }

enum ArtworkStyle { rounded, circle, square }

enum HomeSection {
  continueListening,
  recentlyPlayed,
  recentlyAdded,
  albums,
  artists,
  favorites,
  insights,
}

extension HomeSectionCopy on HomeSection {
  String get label => switch (this) {
    HomeSection.continueListening => 'Continue listening',
    HomeSection.recentlyPlayed => 'Recently played',
    HomeSection.recentlyAdded => 'Recently added',
    HomeSection.albums => 'Albums for you',
    HomeSection.artists => 'Artists in rotation',
    HomeSection.favorites => 'Favorites',
    HomeSection.insights => 'Listening insights',
  };
}

const defaultHomeSections = HomeSection.values;

class AppSettings {
  const AppSettings({
    this.theme = ThemePreference.dark,
    this.accentIndex = 0,
    this.artworkStyle = ArtworkStyle.rounded,
    this.reduceMotion = false,
    this.fadeTransitions = true,
    this.replayGain = false,
    this.speed = 1.0,
    this.homeSections = defaultHomeSections,
    this.hiddenHomeSections = const {},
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
  final List<HomeSection> homeSections;
  final Set<HomeSection> hiddenHomeSections;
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
    'homeSections': [for (final section in homeSections) section.name],
    'hiddenHomeSections': [
      for (final section in HomeSection.values)
        if (hiddenHomeSections.contains(section)) section.name,
    ],
    'onboarded': hasOnboarded,
    'lastImport': lastImportAt?.toIso8601String(),
    'excludedFolders': excludedFolders,
  };

  static AppSettings fromJson(Map<String, Object?> map) {
    T enumValue<T extends Enum>(List<T> values, String? name, T fallback) =>
        values.where((v) => v.name == name).firstOrNull ?? fallback;
    final storedOrder = (map['homeSections'] as List?)
        ?.whereType<String>()
        .map((name) => enumValue(HomeSection.values, name, HomeSection.albums))
        .toList();
    final order = <HomeSection>[];
    for (final section in [...?storedOrder, ...HomeSection.values]) {
      if (!order.contains(section)) order.add(section);
    }
    final storedHidden = (map['hiddenHomeSections'] as List?)
        ?.whereType<String>()
        .map((name) => enumValue(HomeSection.values, name, HomeSection.albums))
        .toSet();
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
      homeSections: order,
      hiddenHomeSections:
          storedHidden ??
          {
            if (map['showRecent'] == false) HomeSection.recentlyAdded,
            if (map['showInsights'] == false) HomeSection.insights,
          },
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
    List<HomeSection>? homeSections,
    Set<HomeSection>? hiddenHomeSections,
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
    homeSections: homeSections ?? this.homeSections,
    hiddenHomeSections: hiddenHomeSections ?? this.hiddenHomeSections,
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
  Future<void> setHomeSections(List<HomeSection> sections) =>
      _update(_value.copyWith(homeSections: sections));
  Future<void> setHomeSectionHidden(HomeSection section, bool hidden) {
    final next = {..._value.hiddenHomeSections};
    hidden ? next.add(section) : next.remove(section);
    return _update(_value.copyWith(hiddenHomeSections: next));
  }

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
