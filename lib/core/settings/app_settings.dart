/// Jezik sučelja.
enum AppLanguage {
  hr('hr'),
  en('en');

  const AppLanguage(this.code);

  final String code;

  static AppLanguage fromCode(Object? raw) {
    for (final value in AppLanguage.values) {
      if (value.code == raw) return value;
    }
    return AppLanguage.hr;
  }
}

/// Strana na kojoj su smješteni gumbi PALI i ŠTIT.
enum AppControlsSide {
  left('left'),
  right('right');

  const AppControlsSide(this.code);

  final String code;

  static AppControlsSide fromCode(Object? raw) {
    for (final value in AppControlsSide.values) {
      if (value.code == raw) return value;
    }
    return AppControlsSide.left;
  }
}

/// Korisničke postavke igre.
class AppSettings {
  const AppSettings({
    this.sound = true,
    this.music = true,
    this.volume = 0.8,
    this.haptics = true,
    this.crtEffect = true,
    this.classicLook = true,
    this.language = AppLanguage.hr,
    this.controlsSide = AppControlsSide.left,
  });

  final bool sound;
  final bool music;

  /// Glasnoća zvuka i glazbe (0.0 – 1.0).
  final double volume;
  final bool haptics;

  /// Blage CRT scanline linije i vinjeta u klasičnom stilu.
  final bool crtEffect;

  /// Klasični arkadni izgled (1980) nasuprot neonskom stilu.
  final bool classicLook;
  final AppLanguage language;

  /// Strana na kojoj su gumbi PALI i ŠTIT (zadano lijevo).
  final AppControlsSide controlsSide;

  AppSettings copyWith({
    bool? sound,
    bool? music,
    double? volume,
    bool? haptics,
    bool? crtEffect,
    bool? classicLook,
    AppLanguage? language,
    AppControlsSide? controlsSide,
  }) {
    return AppSettings(
      sound: sound ?? this.sound,
      music: music ?? this.music,
      volume: (volume ?? this.volume).clamp(0.0, 1.0),
      haptics: haptics ?? this.haptics,
      crtEffect: crtEffect ?? this.crtEffect,
      classicLook: classicLook ?? this.classicLook,
      language: language ?? this.language,
      controlsSide: controlsSide ?? this.controlsSide,
    );
  }

  Map<String, dynamic> toJson() => {
    'sound': sound,
    'music': music,
    'volume': volume,
    'haptics': haptics,
    'crtEffect': crtEffect,
    'classicLook': classicLook,
    'language': language.code,
    'controlsSide': controlsSide.code,
  };

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
    sound: json['sound'] as bool? ?? true,
    music: json['music'] as bool? ?? true,
    volume: ((json['volume'] as num?)?.toDouble() ?? 0.8).clamp(0.0, 1.0),
    haptics: json['haptics'] as bool? ?? true,
    crtEffect: json['crtEffect'] as bool? ?? true,
    classicLook: json['classicLook'] as bool? ?? true,
    language: AppLanguage.fromCode(json['language']),
    controlsSide: AppControlsSide.fromCode(json['controlsSide']),
  );
}
