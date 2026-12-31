import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:keykeeper/models/models.dart';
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

  late Directory tempDir;
  late String dbPath;
  late Directory photosDir;
  late Directory backupsDir;
  late DatabaseService dbService;
  late PhotoStorageService photoService;
  late BackupService backupService;
  late KeyKeeperController controller;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    tempDir = await Directory.systemTemp.createTemp('keykeeper_test_');
    dbPath = p.join(tempDir.path, 'keykeeper.db');
    photosDir = Directory(p.join(tempDir.path, 'photos'));
    backupsDir = Directory(p.join(tempDir.path, 'backups'));

    dbService = DatabaseService(overridePath: dbPath);
    photoService = PhotoStorageService(overridePhotosDir: photosDir);
    backupService = BackupService(
      dbService: dbService,
      photoService: photoService,
      overrideBackupsDir: backupsDir,
    );
    controller = KeyKeeperController(
      dbService: dbService,
      photoService: photoService,
      prefsService: PreferencesService(prefs),
      backupService: backupService,
    );
    await controller.initialize();
  });

  tearDown(() async {
    await dbService.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('Database health check enables foreign keys and passes integrity check', () async {
    final health = await controller.checkDatabaseHealth();
    expect(health.ok, isTrue);
    expect(health.foreignKeysEnabled, isTrue);
    expect(health.schemaVersion, 1);
  });

  test('Full CRUD hierarchy, photos, markers, search, move, borrow/overdue, and persistence restart', () async {
    // 1. Create Room -> Cupboard -> Drawer
    final roomId = await controller.saveRoom(
      name: 'Living Room',
      icon: 'living',
      colorHex: '#0F5C6E',
      notes: 'Main hall',
    );
    final kitchenId = await controller.saveRoom(
      name: 'Kitchen',
      icon: 'kitchen',
      colorHex: '#BF6D28',
    );
    final cupboardId = await controller.saveCupboard(
      roomId: roomId,
      name: 'TV Console',
    );
    final drawerId = await controller.saveDrawer(
      cupboardId: cupboardId,
      name: 'Top Drawer',
    );

    // 2. Save private photo & attach to drawer
    final fakeBytes = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 1, 2, 3, 4]);
    final storagePhotoFile = await photoService.saveBytes(fakeBytes, extension: '.png');
    final storagePhotoId = await controller.addStoragePhoto(
      ref: StorageRef(roomId: roomId, cupboardId: cupboardId, drawerId: drawerId),
      fileName: storagePhotoFile,
      caption: 'Drawer overview',
    );

    // 3. Add items with photo, category, quantity, tags, description
    final itemPhotoFile = await photoService.saveBytes(fakeBytes, extension: '.jpg');
    final keyItemId = await controller.saveItem(
      roomId: roomId,
      cupboardId: cupboardId,
      drawerId: drawerId,
      name: 'Spare House Keys',
      category: 'Keys',
      quantity: 2,
      tags: 'spare, emergency, front-door',
      description: 'Brass keys on red ring',
      photoFileName: itemPhotoFile,
    );
    final drillItemId = await controller.saveItem(
      roomId: kitchenId,
      name: 'Cordless Drill',
      category: 'Tools',
      quantity: 1,
      tags: 'battery, garage',
      description: '18V drill kit',
    );

    // 4. Mark item manually on storage photo
    final markerId = await controller.addPhotoMarker(
      photoId: storagePhotoId,
      itemId: keyItemId,
      xRatio: 0.35,
      yRatio: 0.62,
      label: 'Red ring keys',
    );
    expect(controller.markersForPhoto(storagePhotoId).single.id, markerId);

    // 5. Search & filter
    expect(
      controller.filteredItems(const SearchFilter(query: 'emergency')).map((i) => i.id),
      [keyItemId],
    );
    expect(
      controller.filteredItems(SearchFilter(roomId: kitchenId)).map((i) => i.id),
      [drillItemId],
    );
    expect(
      controller.filteredItems(const SearchFilter(category: 'Tools')).map((i) => i.id),
      [drillItemId],
    );

    // 6. Borrowers & lending (including overdue and quantity protection)
    final borrowerId = await controller.saveBorrower(
      name: 'Priya',
      phone: '9876543210',
      relationship: 'Neighbor',
    );
    final pastDue = DateTime.now().subtract(const Duration(days: 3));
    final loanId = await controller.lendItem(
      itemId: drillItemId,
      borrowerId: borrowerId,
      quantity: 1,
      borrowDate: DateTime.now().subtract(const Duration(days: 10)),
      dueDate: pastDue,
      notes: 'Shelf project',
    );
    expect(controller.overdueLoans.length, 1);
    expect(
      controller.filteredItems(const SearchFilter(availability: AvailabilityFilter.overdue)).map((i) => i.id),
      [drillItemId],
    );
    // Cannot lend more than available
    await expectLater(
      controller.lendItem(
        itemId: drillItemId,
        borrowerId: borrowerId,
        quantity: 1,
        borrowDate: DateTime.now(),
      ),
      throwsA(isA<StateError>()),
    );

    // 7. Mark returned
    await controller.markLoanReturned(loanId);
    expect(controller.overdueLoans, isEmpty);
    expect(controller.returnedLoans.length, 1);

    // 8. Move item to another room & record move history
    final keyItem = controller.itemById(keyItemId)!;
    await controller.moveItem(
      item: keyItem,
      destination: StorageRef(roomId: kitchenId),
      note: 'Easier access',
      clearOldMarkers: true,
    );
    expect(controller.itemById(keyItemId)!.roomId, kitchenId);
    expect(controller.moveHistoryForItem(keyItemId).length, 1);
    expect(controller.markersForItem(keyItemId), isEmpty);

    // 9. Restart persistence verification (close DB & open fresh service/controller)
    await dbService.close();
    final prefs2 = await SharedPreferences.getInstance();
    final db2 = DatabaseService(overridePath: dbPath);
    final controller2 = KeyKeeperController(
      dbService: db2,
      photoService: photoService,
      prefsService: PreferencesService(prefs2),
      backupService: BackupService(
        dbService: db2,
        photoService: photoService,
        overrideBackupsDir: backupsDir,
      ),
    );
    await controller2.initialize();

    expect(controller2.rooms.length, 2);
    expect(controller2.cupboards.length, 1);
    expect(controller2.drawers.length, 1);
    expect(controller2.items.length, 2);
    expect(controller2.storagePhotos.length, 1);
    expect(controller2.borrowers.length, 1);
    expect(controller2.loans.length, 1);
    expect(controller2.moveHistoryForItem(keyItemId).length, 1);
    expect(controller2.resolvePhotoFileSync(itemPhotoFile)!.existsSync(), isTrue);

    await db2.close();
  });

  test('Offline ZIP backup and restore preserves all records and private photos', () async {
    final roomId = await controller.saveRoom(
      name: 'Bedroom',
      icon: 'bedroom',
      colorHex: '#5B5EA6',
    );
    final photoBytes = Uint8List.fromList(List.generate(64, (i) => i));
    final savedName = await photoService.saveBytes(photoBytes, extension: '.jpg');
    await controller.saveItem(
      roomId: roomId,
      name: 'Passport Folder',
      category: 'Documents',
      quantity: 1,
      tags: 'important, travel',
      description: 'Locked pouch',
      photoFileName: savedName,
    );

    final backupInfo = await controller.createBackup();
    expect(File(backupInfo.filePath).existsSync(), isTrue);

    final preview = await controller.inspectBackup(backupInfo.filePath);
    expect(preview.checksumValid, isTrue);
    expect(preview.rooms, 1);
    expect(preview.items, 1);
    expect(preview.photos, 1);

    // Wipe everything
    await controller.deleteRoom(roomId);
    expect(controller.rooms, isEmpty);
    expect(controller.items, isEmpty);
    expect(await photoService.listPhotoFiles(), isEmpty);

    // Restore from ZIP
    await controller.restoreBackup(backupInfo.filePath);
    expect(controller.rooms.length, 1);
    expect(controller.rooms.single.name, 'Bedroom');
    expect(controller.items.length, 1);
    expect(controller.items.single.name, 'Passport Folder');
    final restoredFile = await photoService.resolvePhotoFile(savedName);
    expect(restoredFile, isNotNull);
    expect(await restoredFile!.readAsBytes(), photoBytes);
  });
}
