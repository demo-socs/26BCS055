import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../core/constants.dart';
import '../models/models.dart';

class DatabaseHealth {
  const DatabaseHealth({
    required this.ok,
    required this.integrityMessage,
    required this.foreignKeysEnabled,
    required this.journalMode,
    required this.schemaVersion,
    required this.databaseSizeBytes,
  });

  final bool ok;
  final String integrityMessage;
  final bool foreignKeysEnabled;
  final String journalMode;
  final int schemaVersion;
  final int databaseSizeBytes;
}

class DatabaseService {
  DatabaseService({String? overridePath}) : _overridePath = overridePath;

  final String? _overridePath;
  Database? _db;
  String? _dbPath;

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    return _open();
  }

  Future<String> getDatabasePath() async {
    if (_overridePath != null) return _overridePath;
    if (_dbPath != null) return _dbPath!;
    final docs = await getApplicationDocumentsDirectory();
    final dbDir = Directory(p.join(docs.path, 'keykeeper_data'));
    if (!await dbDir.exists()) {
      await dbDir.create(recursive: true);
    }
    _dbPath = p.join(dbDir.path, AppConstants.dbFileName);
    return _dbPath!;
  }

  Future<Database> _open() async {
    final dbPath = await getDatabasePath();
    _db = await openDatabase(
      dbPath,
      version: AppConstants.dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
        // Enable Write-Ahead Logging for crash resilience and better persistence.
        await db.rawQuery('PRAGMA journal_mode = WAL');
        await db.rawQuery('PRAGMA synchronous = NORMAL');
      },
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      onOpen: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
    );
    return _db!;
  }

  Future<void> close() async {
    if (_db != null && _db!.isOpen) {
      await _db!.close();
    }
    _db = null;
  }

  Future<void> _onCreate(Database db, int version) async {
    final batch = db.batch();

    batch.execute('''
      CREATE TABLE rooms (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        icon TEXT NOT NULL DEFAULT 'living',
        color_hex TEXT NOT NULL DEFAULT '#0F5C6E',
        notes TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    batch.execute('''
      CREATE TABLE cupboards (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        room_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        notes TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (room_id) REFERENCES rooms(id) ON DELETE CASCADE
      )
    ''');

    batch.execute('''
      CREATE TABLE drawers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        cupboard_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        notes TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (cupboard_id) REFERENCES cupboards(id) ON DELETE CASCADE
      )
    ''');

    batch.execute('''
      CREATE TABLE storage_photos (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        room_id INTEGER NOT NULL,
        cupboard_id INTEGER,
        drawer_id INTEGER,
        file_name TEXT NOT NULL,
        caption TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL,
        FOREIGN KEY (room_id) REFERENCES rooms(id) ON DELETE CASCADE,
        FOREIGN KEY (cupboard_id) REFERENCES cupboards(id) ON DELETE CASCADE,
        FOREIGN KEY (drawer_id) REFERENCES drawers(id) ON DELETE CASCADE
      )
    ''');

    batch.execute('''
      CREATE TABLE items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        room_id INTEGER NOT NULL,
        cupboard_id INTEGER,
        drawer_id INTEGER,
        name TEXT NOT NULL,
        category TEXT NOT NULL DEFAULT 'Other',
        quantity INTEGER NOT NULL DEFAULT 1 CHECK (quantity >= 1),
        tags TEXT NOT NULL DEFAULT '',
        description TEXT NOT NULL DEFAULT '',
        photo_file_name TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (room_id) REFERENCES rooms(id) ON DELETE CASCADE,
        FOREIGN KEY (cupboard_id) REFERENCES cupboards(id) ON DELETE CASCADE,
        FOREIGN KEY (drawer_id) REFERENCES drawers(id) ON DELETE CASCADE
      )
    ''');

    batch.execute('''
      CREATE TABLE photo_markers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        photo_id INTEGER NOT NULL,
        item_id INTEGER,
        x_ratio REAL NOT NULL CHECK (x_ratio >= 0.0 AND x_ratio <= 1.0),
        y_ratio REAL NOT NULL CHECK (y_ratio >= 0.0 AND y_ratio <= 1.0),
        label TEXT NOT NULL,
        color_hex TEXT NOT NULL DEFAULT '#E07A22',
        created_at TEXT NOT NULL,
        FOREIGN KEY (photo_id) REFERENCES storage_photos(id) ON DELETE CASCADE,
        FOREIGN KEY (item_id) REFERENCES items(id) ON DELETE SET NULL
      )
    ''');

    batch.execute('''
      CREATE TABLE borrowers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        phone TEXT NOT NULL DEFAULT '',
        relationship TEXT NOT NULL DEFAULT '',
        notes TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    batch.execute('''
      CREATE TABLE loans (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        item_id INTEGER NOT NULL,
        borrower_id INTEGER NOT NULL,
        quantity INTEGER NOT NULL DEFAULT 1 CHECK (quantity >= 1),
        borrow_date TEXT NOT NULL,
        due_date TEXT,
        returned_date TEXT,
        notes TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (item_id) REFERENCES items(id) ON DELETE CASCADE,
        FOREIGN KEY (borrower_id) REFERENCES borrowers(id) ON DELETE CASCADE
      )
    ''');

    batch.execute('''
      CREATE TABLE move_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        item_id INTEGER NOT NULL,
        from_location TEXT NOT NULL,
        to_location TEXT NOT NULL,
        moved_at TEXT NOT NULL,
        note TEXT NOT NULL DEFAULT '',
        FOREIGN KEY (item_id) REFERENCES items(id) ON DELETE CASCADE
      )
    ''');

    // Performance indexes for search, hierarchy navigation, and loan lookups.
    batch.execute('CREATE INDEX idx_cupboards_room ON cupboards(room_id)');
    batch.execute('CREATE INDEX idx_drawers_cupboard ON drawers(cupboard_id)');
    batch.execute('CREATE INDEX idx_photos_room ON storage_photos(room_id)');
    batch.execute('CREATE INDEX idx_photos_cupboard ON storage_photos(cupboard_id)');
    batch.execute('CREATE INDEX idx_photos_drawer ON storage_photos(drawer_id)');
    batch.execute('CREATE INDEX idx_items_room ON items(room_id)');
    batch.execute('CREATE INDEX idx_items_cupboard ON items(cupboard_id)');
    batch.execute('CREATE INDEX idx_items_drawer ON items(drawer_id)');
    batch.execute('CREATE INDEX idx_items_name ON items(name COLLATE NOCASE)');
    batch.execute('CREATE INDEX idx_items_category ON items(category COLLATE NOCASE)');
    batch.execute('CREATE INDEX idx_markers_photo ON photo_markers(photo_id)');
    batch.execute('CREATE INDEX idx_markers_item ON photo_markers(item_id)');
    batch.execute('CREATE INDEX idx_loans_item ON loans(item_id)');
    batch.execute('CREATE INDEX idx_loans_borrower ON loans(borrower_id)');
    batch.execute('CREATE INDEX idx_loans_returned ON loans(returned_date)');
    batch.execute('CREATE INDEX idx_moves_item ON move_history(item_id)');

    await batch.commit(noResult: true);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Future schema migrations go here safely without dropping user data.
  }

  Future<DatabaseHealth> verifyIntegrity() async {
    final db = await database;
    final integrityRows = await db.rawQuery('PRAGMA integrity_check');
    final integrityMsg = integrityRows.isNotEmpty
        ? (integrityRows.first.values.first?.toString() ?? 'unknown')
        : 'unknown';
    final fkRows = await db.rawQuery('PRAGMA foreign_keys');
    final fkEnabled = fkRows.isNotEmpty && fkRows.first.values.first == 1;
    final journalRows = await db.rawQuery('PRAGMA journal_mode');
    final journalMode = journalRows.isNotEmpty
        ? (journalRows.first.values.first?.toString() ?? 'unknown')
        : 'unknown';
    final version = await db.getVersion();
    final dbPath = await getDatabasePath();
    final file = File(dbPath);
    final size = await file.exists() ? await file.length() : 0;

    return DatabaseHealth(
      ok: integrityMsg.toLowerCase() == 'ok',
      integrityMessage: integrityMsg,
      foreignKeysEnabled: fkEnabled,
      journalMode: journalMode,
      schemaVersion: version,
      databaseSizeBytes: size,
    );
  }

  // ==================== ROOMS ====================

  Future<List<RoomModel>> getRooms() async {
    final db = await database;
    final rows = await db.query('rooms', orderBy: 'name COLLATE NOCASE ASC');
    return rows.map(RoomModel.fromMap).toList();
  }

  Future<int> insertRoom(RoomModel room) async {
    final db = await database;
    return db.insert('rooms', room.toMap());
  }

  Future<void> updateRoom(RoomModel room) async {
    final db = await database;
    await db.update('rooms', room.toMap(), where: 'id = ?', whereArgs: [room.id]);
  }

  /// Deletes a room and returns any private photo filenames that should be removed from disk.
  Future<List<String>> deleteRoom(int roomId) async {
    final db = await database;
    return db.transaction((txn) async {
      final storagePhotos = await txn.query(
        'storage_photos',
        columns: ['file_name'],
        where: 'room_id = ?',
        whereArgs: [roomId],
      );
      final itemPhotos = await txn.query(
        'items',
        columns: ['photo_file_name'],
        where: 'room_id = ? AND photo_file_name IS NOT NULL',
        whereArgs: [roomId],
      );
      await txn.delete('rooms', where: 'id = ?', whereArgs: [roomId]);
      return _collectPhotoNames(storagePhotos, itemPhotos);
    });
  }

  // ==================== CUPBOARDS ====================

  Future<List<CupboardModel>> getCupboards() async {
    final db = await database;
    final rows = await db.query('cupboards', orderBy: 'name COLLATE NOCASE ASC');
    return rows.map(CupboardModel.fromMap).toList();
  }

  Future<int> insertCupboard(CupboardModel cupboard) async {
    final db = await database;
    return db.insert('cupboards', cupboard.toMap());
  }

  Future<void> updateCupboard(CupboardModel cupboard) async {
    final db = await database;
    await db.update('cupboards', cupboard.toMap(), where: 'id = ?', whereArgs: [cupboard.id]);
  }

  Future<List<String>> deleteCupboard(int cupboardId) async {
    final db = await database;
    return db.transaction((txn) async {
      final storagePhotos = await txn.query(
        'storage_photos',
        columns: ['file_name'],
        where: 'cupboard_id = ?',
        whereArgs: [cupboardId],
      );
      final itemPhotos = await txn.query(
        'items',
        columns: ['photo_file_name'],
        where: 'cupboard_id = ? AND photo_file_name IS NOT NULL',
        whereArgs: [cupboardId],
      );
      await txn.delete('cupboards', where: 'id = ?', whereArgs: [cupboardId]);
      return _collectPhotoNames(storagePhotos, itemPhotos);
    });
  }

  // ==================== DRAWERS ====================

  Future<List<DrawerModel>> getDrawers() async {
    final db = await database;
    final rows = await db.query('drawers', orderBy: 'name COLLATE NOCASE ASC');
    return rows.map(DrawerModel.fromMap).toList();
  }

  Future<int> insertDrawer(DrawerModel drawer) async {
    final db = await database;
    return db.insert('drawers', drawer.toMap());
  }

  Future<void> updateDrawer(DrawerModel drawer) async {
    final db = await database;
    await db.update('drawers', drawer.toMap(), where: 'id = ?', whereArgs: [drawer.id]);
  }

  Future<List<String>> deleteDrawer(int drawerId) async {
    final db = await database;
    return db.transaction((txn) async {
      final storagePhotos = await txn.query(
        'storage_photos',
        columns: ['file_name'],
        where: 'drawer_id = ?',
        whereArgs: [drawerId],
      );
      final itemPhotos = await txn.query(
        'items',
        columns: ['photo_file_name'],
        where: 'drawer_id = ? AND photo_file_name IS NOT NULL',
        whereArgs: [drawerId],
      );
      await txn.delete('drawers', where: 'id = ?', whereArgs: [drawerId]);
      return _collectPhotoNames(storagePhotos, itemPhotos);
    });
  }

  // ==================== STORAGE PHOTOS ====================

  Future<List<StoragePhotoModel>> getStoragePhotos() async {
    final db = await database;
    final rows = await db.query('storage_photos', orderBy: 'created_at DESC');
    return rows.map(StoragePhotoModel.fromMap).toList();
  }

  Future<int> insertStoragePhoto(StoragePhotoModel photo) async {
    final db = await database;
    return db.insert('storage_photos', photo.toMap());
  }

  Future<void> updateStoragePhotoCaption(int id, String caption) async {
    final db = await database;
    await db.update(
      'storage_photos',
      {'caption': caption},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<String?> deleteStoragePhoto(int id) async {
    final db = await database;
    return db.transaction((txn) async {
      final rows = await txn.query(
        'storage_photos',
        columns: ['file_name'],
        where: 'id = ?',
        whereArgs: [id],
      );
      await txn.delete('storage_photos', where: 'id = ?', whereArgs: [id]);
      if (rows.isEmpty) return null;
      return rows.first['file_name'] as String?;
    });
  }

  // ==================== PHOTO MARKERS ====================

  Future<List<PhotoMarkerModel>> getPhotoMarkers() async {
    final db = await database;
    final rows = await db.query('photo_markers', orderBy: 'created_at ASC');
    return rows.map(PhotoMarkerModel.fromMap).toList();
  }

  Future<int> insertPhotoMarker(PhotoMarkerModel marker) async {
    final db = await database;
    return db.insert('photo_markers', marker.toMap());
  }

  Future<void> updatePhotoMarker(PhotoMarkerModel marker) async {
    final db = await database;
    await db.update(
      'photo_markers',
      marker.toMap(),
      where: 'id = ?',
      whereArgs: [marker.id],
    );
  }

  Future<void> deletePhotoMarker(int id) async {
    final db = await database;
    await db.delete('photo_markers', where: 'id = ?', whereArgs: [id]);
  }

  // ==================== ITEMS ====================

  Future<List<ItemModel>> getItems() async {
    final db = await database;
    final rows = await db.query('items', orderBy: 'updated_at DESC');
    return rows.map(ItemModel.fromMap).toList();
  }

  Future<int> insertItem(ItemModel item) async {
    final db = await database;
    return db.insert('items', item.toMap());
  }

  Future<void> updateItem(ItemModel item) async {
    final db = await database;
    await db.update('items', item.toMap(), where: 'id = ?', whereArgs: [item.id]);
  }

  Future<void> moveItem({
    required int itemId,
    required int newRoomId,
    int? newCupboardId,
    int? newDrawerId,
    required String fromLocation,
    required String toLocation,
    String note = '',
    bool clearOldMarkers = true,
  }) async {
    final db = await database;
    final now = DateTime.now().toIso8601String();
    await db.transaction((txn) async {
      await txn.update(
        'items',
        {
          'room_id': newRoomId,
          'cupboard_id': newCupboardId,
          'drawer_id': newDrawerId,
          'updated_at': now,
        },
        where: 'id = ?',
        whereArgs: [itemId],
      );
      await txn.insert('move_history', {
        'item_id': itemId,
        'from_location': fromLocation,
        'to_location': toLocation,
        'moved_at': now,
        'note': note,
      });
      if (clearOldMarkers) {
        await txn.delete('photo_markers', where: 'item_id = ?', whereArgs: [itemId]);
      }
    });
  }

  Future<String?> deleteItem(int itemId) async {
    final db = await database;
    return db.transaction((txn) async {
      final rows = await txn.query(
        'items',
        columns: ['photo_file_name'],
        where: 'id = ?',
        whereArgs: [itemId],
      );
      await txn.delete('items', where: 'id = ?', whereArgs: [itemId]);
      if (rows.isEmpty) return null;
      return rows.first['photo_file_name'] as String?;
    });
  }

  // ==================== BORROWERS ====================

  Future<List<BorrowerModel>> getBorrowers() async {
    final db = await database;
    final rows = await db.query('borrowers', orderBy: 'name COLLATE NOCASE ASC');
    return rows.map(BorrowerModel.fromMap).toList();
  }

  Future<int> insertBorrower(BorrowerModel borrower) async {
    final db = await database;
    return db.insert('borrowers', borrower.toMap());
  }

  Future<void> updateBorrower(BorrowerModel borrower) async {
    final db = await database;
    await db.update('borrowers', borrower.toMap(), where: 'id = ?', whereArgs: [borrower.id]);
  }

  Future<void> deleteBorrower(int borrowerId) async {
    final db = await database;
    await db.delete('borrowers', where: 'id = ?', whereArgs: [borrowerId]);
  }

  // ==================== LOANS ====================

  Future<List<LoanModel>> getLoans() async {
    final db = await database;
    final rows = await db.query('loans', orderBy: 'borrow_date DESC, id DESC');
    return rows.map(LoanModel.fromMap).toList();
  }

  Future<int> insertLoanAtomic(LoanModel loan) async {
    final db = await database;
    return db.transaction((txn) async {
      final itemRows = await txn.query(
        'items',
        columns: ['quantity'],
        where: 'id = ?',
        whereArgs: [loan.itemId],
      );
      if (itemRows.isEmpty) {
        throw StateError('Selected item no longer exists.');
      }
      final totalQty = (itemRows.first['quantity'] as int?) ?? 1;
      final activeRows = await txn.rawQuery(
        'SELECT COALESCE(SUM(quantity), 0) AS borrowed FROM loans WHERE item_id = ? AND returned_date IS NULL',
        [loan.itemId],
      );
      final borrowed = (activeRows.first['borrowed'] as int?) ?? 0;
      final available = totalQty - borrowed;
      if (loan.quantity > available) {
        throw StateError('Only $available available to lend.');
      }
      return txn.insert('loans', loan.toMap());
    });
  }

  Future<void> markLoanReturned(int loanId, DateTime returnedDate) async {
    final db = await database;
    await db.update(
      'loans',
      {
        'returned_date': returnedDate.toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [loanId],
    );
  }

  Future<void> deleteLoan(int loanId) async {
    final db = await database;
    await db.delete('loans', where: 'id = ?', whereArgs: [loanId]);
  }

  // ==================== MOVE HISTORY ====================

  Future<List<MoveHistoryModel>> getMoveHistory() async {
    final db = await database;
    final rows = await db.query('move_history', orderBy: 'moved_at DESC, id DESC');
    return rows.map(MoveHistoryModel.fromMap).toList();
  }

  // ==================== BACKUP & RESTORE ====================

  Future<Map<String, List<Map<String, Object?>>>> exportAllTables() async {
    final db = await database;
    return {
      'rooms': await db.query('rooms', orderBy: 'id ASC'),
      'cupboards': await db.query('cupboards', orderBy: 'id ASC'),
      'drawers': await db.query('drawers', orderBy: 'id ASC'),
      'storage_photos': await db.query('storage_photos', orderBy: 'id ASC'),
      'items': await db.query('items', orderBy: 'id ASC'),
      'photo_markers': await db.query('photo_markers', orderBy: 'id ASC'),
      'borrowers': await db.query('borrowers', orderBy: 'id ASC'),
      'loans': await db.query('loans', orderBy: 'id ASC'),
      'move_history': await db.query('move_history', orderBy: 'id ASC'),
    };
  }

  /// Replaces all database rows atomically inside a single transaction.
  /// If any insert fails, SQLite rolls back the entire restore automatically.
  Future<void> importAllTablesAtomically(Map<String, List<Map<String, Object?>>> tables) async {
    final db = await database;
    await db.transaction((txn) async {
      // Clear children before parents so foreign keys stay satisfied.
      const deleteOrder = [
        'move_history',
        'loans',
        'photo_markers',
        'items',
        'storage_photos',
        'drawers',
        'cupboards',
        'borrowers',
        'rooms',
      ];
      for (final table in deleteOrder) {
        await txn.delete(table);
      }

      // Insert parents before children.
      const insertOrder = [
        'rooms',
        'borrowers',
        'cupboards',
        'drawers',
        'storage_photos',
        'items',
        'photo_markers',
        'loans',
        'move_history',
      ];
      for (final table in insertOrder) {
        final rows = tables[table] ?? const [];
        for (final row in rows) {
          await txn.insert(table, Map<String, Object?>.from(row));
        }
      }
    });
  }

  List<String> _collectPhotoNames(
    List<Map<String, Object?>> storagePhotos,
    List<Map<String, Object?>> itemPhotos,
  ) {
    final names = <String>{};
    for (final row in storagePhotos) {
      final name = row['file_name'] as String?;
      if (name != null && name.isNotEmpty) names.add(name);
    }
    for (final row in itemPhotos) {
      final name = row['photo_file_name'] as String?;
      if (name != null && name.isNotEmpty) names.add(name);
    }
    return names.toList();
  }
}
