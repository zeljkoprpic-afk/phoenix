import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'core/audio/audio_service.dart';
import 'core/settings/settings_controller.dart';
import 'core/storage/app_storage.dart';
import 'core/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Phoenix se igra isključivo uspravno (portret, 224×256 kao original).
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: AppColors.background,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
    );
  }

  final storage = AppStorage();
  final settings = await storage.loadSettings();
  final controller = SettingsController(initial: settings, storage: storage);

  unawaited(
    AudioService.instance.init(
      enabled: settings.sound,
      musicEnabled: settings.music,
      volume: settings.volume,
    ),
  );

  runApp(PhoenixApp(storage: storage, settings: controller));
}
