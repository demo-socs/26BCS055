import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'providers/keykeeper_controller.dart';
import 'services/backup_service.dart';
import 'services/database_service.dart';
import 'services/photo_storage_service.dart';
import 'services/preferences_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  final dbService = DatabaseService();
  final photoService = PhotoStorageService();
  final prefsService = PreferencesService(prefs);
  final backupService = BackupService(
    dbService: dbService,
    photoService: photoService,
  );

  final controller = KeyKeeperController(
    dbService: dbService,
    photoService: photoService,
    prefsService: prefsService,
    backupService: backupService,
  );

  await controller.initialize();
  runApp(KeyKeeperApp(controller: controller));
}
