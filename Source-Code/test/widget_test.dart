import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keykeeper/app.dart';
import 'package:keykeeper/providers/keykeeper_controller.dart';
import 'package:keykeeper/services/backup_service.dart';
import 'package:keykeeper/services/database_service.dart';
import 'package:keykeeper/services/photo_storage_service.dart';
import 'package:keykeeper/services/preferences_service.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  testWidgets('KeyKeeper shell renders all 4 tabs and displays saved items & overdue badge', (tester) async {
    late Directory tempDir;
    late DatabaseService dbService;
    late KeyKeeperController controller;

    await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      tempDir = await Directory.systemTemp.createTemp('keykeeper_widget_');
      dbService = DatabaseService(overridePath: p.join(tempDir.path, 'kk.db'));
      final photoService = PhotoStorageService(
        overridePhotosDir: Directory(p.join(tempDir.path, 'photos')),
      );
      final backupService = BackupService(
        dbService: dbService,
        photoService: photoService,
        overrideBackupsDir: Directory(p.join(tempDir.path, 'backups')),
      );
      controller = KeyKeeperController(
        dbService: dbService,
        photoService: photoService,
        prefsService: PreferencesService(prefs),
        backupService: backupService,
      );
      await controller.initialize();

      final roomId = await controller.saveRoom(
        name: 'Study',
        icon: 'office',
        colorHex: '#2B7A5B',
      );
      final itemId = await controller.saveItem(
        roomId: roomId,
        name: 'USB-C Hub',
        category: 'Electronics',
        quantity: 1,
        tags: 'work, adapter',
        description: '7-port aluminum hub',
      );
      final borrowerId = await controller.saveBorrower(name: 'Arjun');
      await controller.lendItem(
        itemId: itemId,
        borrowerId: borrowerId,
        quantity: 1,
        borrowDate: DateTime.now().subtract(const Duration(days: 8)),
        dueDate: DateTime.now().subtract(const Duration(days: 2)),
      );
    });

    await tester.pumpWidget(KeyKeeperApp(controller: controller));
    await tester.pumpAndSettle();

    // Home screen renders
    expect(find.text('KeyKeeper'), findsOneWidget);
    expect(find.text('1 overdue item'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Study'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Study'), findsWidgets);

    // Bottom navigation destinations exist
    final navBar = find.byType(NavigationBar);
    expect(find.descendant(of: navBar, matching: find.text('Home')), findsOneWidget);
    expect(find.descendant(of: navBar, matching: find.text('Locations')), findsOneWidget);
    expect(find.descendant(of: navBar, matching: find.text('Search')), findsOneWidget);
    expect(find.descendant(of: navBar, matching: find.text('Borrowed')), findsOneWidget);

    // Navigate to Search tab and verify item + location shown
    await tester.tap(find.descendant(of: navBar, matching: find.text('Search')));
    await tester.pumpAndSettle();
    expect(find.text('USB-C Hub'), findsOneWidget);
    expect(find.text('Study'), findsWidgets);

    // Navigate to Borrowed tab -> Overdue sub-tab
    await tester.tap(find.descendant(of: navBar, matching: find.text('Borrowed')));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(TabBar), matching: find.text('Overdue')));
    await tester.pumpAndSettle();
    expect(find.text('Arjun • Qty 1'), findsOneWidget);
    expect(find.text('Mark Returned'), findsOneWidget);

    // Navigate to Locations tab
    await tester.tap(find.descendant(of: navBar, matching: find.text('Locations')));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.add_home_work_rounded), findsOneWidget);

    await tester.runAsync(() async {
      await dbService.close();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });
  });
}
