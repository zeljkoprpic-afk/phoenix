import 'package:flutter/foundation.dart';

import '../audio/audio_service.dart';
import '../i18n/strings.dart';
import '../storage/app_storage.dart';
import 'app_settings.dart';

/// Drži i sprema korisničke postavke.
class SettingsController extends ChangeNotifier {
  SettingsController({required AppSettings initial, AppStorage? storage}) {
    _settings = initial;
    _storage = storage;
  }

  AppSettings _settings = const AppSettings();
  AppStorage? _storage;

  AppSettings get settings => _settings;
  bool get sound => _settings.sound;
  bool get music => _settings.music;
  double get volume => _settings.volume;
  bool get haptics => _settings.haptics;
  bool get crtEffect => _settings.crtEffect;
  bool get classicLook => _settings.classicLook;
  AppLanguage get language => _settings.language;
  AppControlsSide get controlsSide => _settings.controlsSide;
  Strings get strings => Strings(_settings.language);

  Future<void> _apply(AppSettings value) async {
    _settings = value;
    notifyListeners();
    await _storage?.saveSettings(value);
  }

  Future<void> setSound(bool value) {
    AudioService.instance.setEnabled(value);
    return _apply(_settings.copyWith(sound: value));
  }

  Future<void> setMusic(bool value) {
    AudioService.instance.setMusicEnabled(value);
    return _apply(_settings.copyWith(music: value));
  }

  Future<void> setVolume(double value) {
    AudioService.instance.setVolume(value);
    return _apply(_settings.copyWith(volume: value));
  }

  Future<void> setHaptics(bool value) =>
      _apply(_settings.copyWith(haptics: value));

  Future<void> setCrtEffect(bool value) =>
      _apply(_settings.copyWith(crtEffect: value));

  Future<void> setClassicLook(bool value) =>
      _apply(_settings.copyWith(classicLook: value));

  Future<void> setLanguage(AppLanguage value) =>
      _apply(_settings.copyWith(language: value));

  Future<void> setControlsSide(AppControlsSide value) =>
      _apply(_settings.copyWith(controlsSide: value));
}
