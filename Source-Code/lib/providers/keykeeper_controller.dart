import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/models.dart';
import '../services/backup_service.dart';
import '../services/database_service.dart';
import '../services/photo_storage_service.dart';
import '../services/preferences_service.dart';
import '../utils/formatters.dart';

class KeyKeeperController extends ChangeNotifier {
  KeyKeeperController({
    required this.dbService,
    required this.photoService,
    required this.prefsService,
    required this.backupService,
  }) {
    _themeMode = prefsService.themeMode;
    _defaultLoanDays = prefsService.defaultLoanDays;
    _lastBackupAt = prefsService.lastBackupAt;
    _showMarkerLabels = prefsService.showMarkerLabels;
  }

  final DatabaseService dbService;
  final PhotoStorageService photoService;
  final PreferencesService prefsService;
  final BackupService backupService;

  bool _isLoading = true;
  String? _lastError;
  int _selectedTabIndex = 0;

  ThemeMode _themeMode = ThemeMode.system;
  int _defaultLoanDays = 7;
  DateTime? _lastBackupAt;
  bool _showMarkerLabels = true;
  String? _photosDirPath;

  List<RoomModel> _rooms = [];
  List<CupboardModel> _cupboards = [];
  List<DrawerModel> _drawers = [];
  List<StoragePhotoModel> _storagePhotos = [];
  List<PhotoMarkerModel> _photoMarkers = [];
  List<ItemModel> _items = [];
  List<BorrowerModel> _borrowers = [];
  List<LoanModel> _loans = [];
  List<MoveHistoryModel> _moveHistory = [];

  SearchFilter _searchFilter = const SearchFilter();

  // Getters
  bool get isLoading => _isLoading;
  String? get lastError => _lastError;
  int get selectedTabIndex => _selectedTabIndex;
  ThemeMode get themeMode => _themeMode;
  int get defaultLoanDays => _defaultLoanDays;
  DateTime? get lastBackupAt => _lastBackupAt;
  bool get showMarkerLabels => _showMarkerLabels;
  String? get photosDirPath => _photosDirPath;

  List<RoomModel> get rooms => List.unmodifiable(_rooms);
  List<CupboardModel> get cupboards => List.unmodifiable(_cupboards);
  List<DrawerModel> get drawers => List.unmodifiable(_drawers);
  List<StoragePhotoModel> get storagePhotos => List.unmodifiable(_storagePhotos);
  List<PhotoMarkerModel> get photoMarkers => List.unmodifiable(_photoMarkers);
  List<ItemModel> get items => List.unmodifiable(_items);
  List<BorrowerModel> get borrowers => List.unmodifiable(_borrowers);
  List<LoanModel> get loans => List.unmodifiable(_loans);
  List<MoveHistoryModel> get moveHistory => List.unmodifiable(_moveHistory);
  SearchFilter get searchFilter => _searchFilter;

  Future<void> initialize() async {
    _isLoading = true;
    _lastError = null;
    notifyListeners();
    try {
      final dir = await photoService.getPhotosDir();
      _photosDirPath = dir.path;
      await reloadAll();
    } catch (e) {
      _lastError = 'Failed to load local database: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> reloadAll() async {
    final results = await Future.wait([
      dbService.getRooms(),
      dbService.getCupboards(),
      dbService.getDrawers(),
      dbService.getStoragePhotos(),
      dbService.getPhotoMarkers(),
      dbService.getItems(),
      dbService.getBorrowers(),
      dbService.getLoans(),
      dbService.getMoveHistory(),
    ]);
    _rooms = results[0] as List<RoomModel>;
    _cupboards = results[1] as List<CupboardModel>;
    _drawers = results[2] as List<DrawerModel>;
    _storagePhotos = results[3] as List<StoragePhotoModel>;
    _photoMarkers = results[4] as List<PhotoMarkerModel>;
    _items = results[5] as List<ItemModel>;
    _borrowers = results[6] as List<BorrowerModel>;
    _loans = results[7] as List<LoanModel>;
    _moveHistory = results[8] as List<MoveHistoryModel>;
    notifyListeners();
  }

  void setTab(int index) {
    if (_selectedTabIndex == index) return;
    _selectedTabIndex = index;
    notifyListeners();
  }

  void openSearchWithFilter(SearchFilter filter) {
    _searchFilter = filter;
    _selectedTabIndex = 2;
    notifyListeners();
  }

  void updateSearchFilter(SearchFilter filter) {
    _searchFilter = filter;
    notifyListeners();
  }

  void clearSearchFilter() {
    _searchFilter = const SearchFilter();
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    await prefsService.setThemeMode(mode);
    notifyListeners();
  }

  Future<void> setDefaultLoanDays(int days) async {
    _defaultLoanDays = days.clamp(1, 365);
    await prefsService.setDefaultLoanDays(_defaultLoanDays);
    notifyListeners();
  }

  Future<void> setShowMarkerLabels(bool value) async {
    _showMarkerLabels = value;
    await prefsService.setShowMarkerLabels(value);
    notifyListeners();
  }

  // ==================== PHOTO HELPERS ====================

  File? resolvePhotoFileSync(String? fileName) {
    if (fileName == null || fileName.trim().isEmpty || _photosDirPath == null) return null;
    final sanitized = fileName.replaceAll('\\', '/').split('/').last;
    return File('$_photosDirPath${Platform.pathSeparator}$sanitized');
  }

  Future<String?> pickAndSavePrivatePhoto(ImageSource source) {
    return photoService.pickAndSavePhoto(source);
  }

  // ==================== LOOKUPS ====================

  RoomModel? roomById(int? id) {
    if (id == null) return null;
    for (final r in _rooms) {
      if (r.id == id) return r;
    }
    return null;
  }

  CupboardModel? cupboardById(int? id) {
    if (id == null) return null;
    for (final c in _cupboards) {
      if (c.id == id) return c;
    }
    return null;
  }

  DrawerModel? drawerById(int? id) {
    if (id == null) return null;
    for (final d in _drawers) {
      if (d.id == id) return d;
    }
    return null;
  }

  ItemModel? itemById(int? id) {
    if (id == null) return null;
    for (final i in _items) {
      if (i.id == id) return i;
    }
    return null;
  }

  BorrowerModel? borrowerById(int? id) {
    if (id == null) return null;
    for (final b in _borrowers) {
      if (b.id == id) return b;
    }
    return null;
  }

  StoragePhotoModel? storagePhotoById(int? id) {
    if (id == null) return null;
    for (final p in _storagePhotos) {
      if (p.id == id) return p;
    }
    return null;
  }

  List<CupboardModel> cupboardsInRoom(int roomId) =>
      _cupboards.where((c) => c.roomId == roomId).toList();

  List<DrawerModel> drawersInCupboard(int cupboardId) =>
      _drawers.where((d) => d.cupboardId == cupboardId).toList();

  int drawerCountInRoom(int roomId) {
    final cIds = cupboardsInRoom(roomId).map((c) => c.id).toSet();
    return _drawers.where((d) => cIds.contains(d.cupboardId)).length;
  }

  String formatLocation({required int roomId, int? cupboardId, int? drawerId}) {
    final parts = <String>[];
    final room = roomById(roomId);
    parts.add(room?.name ?? 'Unknown Room');
    if (cupboardId != null) {
      final cupboard = cupboardById(cupboardId);
      if (cupboard != null) parts.add(cupboard.name);
    }
    if (drawerId != null) {
      final drawer = drawerById(drawerId);
      if (drawer != null) parts.add(drawer.name);
    }
    return parts.join(' › ');
  }

  String storageTitle(StorageRef ref) {
    if (ref.drawerId != null) return drawerById(ref.drawerId)?.name ?? 'Drawer';
    if (ref.cupboardId != null) return cupboardById(ref.cupboardId)?.name ?? 'Cupboard';
    return roomById(ref.roomId)?.name ?? 'Room';
  }

  List<ItemModel> itemsDirectlyInStorage(StorageRef ref) {
    return _items.where((item) {
      if (ref.drawerId != null) {
        return item.drawerId == ref.drawerId;
      }
      if (ref.cupboardId != null) {
        return item.cupboardId == ref.cupboardId && item.drawerId == null;
      }
      return item.roomId == ref.roomId && item.cupboardId == null && item.drawerId == null;
    }).toList();
  }

  List<ItemModel> allItemsUnderStorage(StorageRef ref) {
    return _items.where((item) {
      if (ref.drawerId != null) return item.drawerId == ref.drawerId;
      if (ref.cupboardId != null) return item.cupboardId == ref.cupboardId;
      return item.roomId == ref.roomId;
    }).toList();
  }

  int itemCountInRoom(int roomId) => _items.where((i) => i.roomId == roomId).length;
  int itemCountInCupboard(int cupboardId) => _items.where((i) => i.cupboardId == cupboardId).length;
  int itemCountInDrawer(int drawerId) => _items.where((i) => i.drawerId == drawerId).length;

  List<StoragePhotoModel> photosForStorage(StorageRef ref) {
    return _storagePhotos.where((photo) {
      if (ref.drawerId != null) return photo.drawerId == ref.drawerId;
      if (ref.cupboardId != null) {
        return photo.cupboardId == ref.cupboardId && photo.drawerId == null;
      }
      return photo.roomId == ref.roomId && photo.cupboardId == null && photo.drawerId == null;
    }).toList();
  }

  int photoCountUnderRoom(int roomId) => _storagePhotos.where((p) => p.roomId == roomId).length;

  List<PhotoMarkerModel> markersForPhoto(int photoId) =>
      _photoMarkers.where((m) => m.photoId == photoId).toList();

  List<PhotoMarkerModel> markersForItem(int itemId) =>
      _photoMarkers.where((m) => m.itemId == itemId).toList();

  List<LoanModel> loansForItem(int itemId) =>
      _loans.where((l) => l.itemId == itemId).toList();

  List<LoanModel> loansForBorrower(int borrowerId) =>
      _loans.where((l) => l.borrowerId == borrowerId).toList();

  List<MoveHistoryModel> moveHistoryForItem(int itemId) =>
      _moveHistory.where((m) => m.itemId == itemId).toList();

  int borrowedQtyForItem(int itemId) {
    int total = 0;
    for (final loan in _loans) {
      if (loan.itemId == itemId && loan.isActive) {
        total += loan.quantity;
      }
    }
    return total;
  }

  int availableQtyForItem(ItemModel item) {
    if (item.id == null) return item.quantity;
    final avail = item.quantity - borrowedQtyForItem(item.id!);
    return avail < 0 ? 0 : avail;
  }

  bool isItemOverdue(int itemId, {DateTime? now}) =>
      _loans.any((l) => l.itemId == itemId && l.isOverdue(now: now));

  bool isItemBorrowed(int itemId) =>
      _loans.any((l) => l.itemId == itemId && l.isActive);

  List<LoanModel> get activeLoans =>
      _loans.where((l) => l.isActive).toList()
        ..sort((a, b) {
          final aDue = a.dueDate ?? DateTime(2100);
          final bDue = b.dueDate ?? DateTime(2100);
          return aDue.compareTo(bDue);
        });

  List<LoanModel> get overdueLoans =>
      activeLoans.where((l) => l.isOverdue()).toList();

  List<LoanModel> get currentlyBorrowedNotOverdue =>
      activeLoans.where((l) => !l.isOverdue()).toList();

  List<LoanModel> get returnedLoans =>
      _loans.where((l) => l.isReturned).toList()
        ..sort((a, b) => (b.returnedDate ?? b.updatedAt).compareTo(a.returnedDate ?? a.updatedAt));

  DashboardStats get stats {
    int totalQty = 0;
    int borrowedItemCount = 0;
    for (final item in _items) {
      totalQty += item.quantity;
      if (item.id != null && isItemBorrowed(item.id!)) {
        borrowedItemCount++;
      }
    }
    return DashboardStats(
      rooms: _rooms.length,
      cupboards: _cupboards.length,
      drawers: _drawers.length,
      items: _items.length,
      totalQuantity: totalQty,
      borrowedItems: borrowedItemCount,
      overdueLoans: overdueLoans.length,
      photos: _storagePhotos.length,
      borrowers: _borrowers.length,
    );
  }

  List<String> get usedCategories {
    final cats = <String>{};
    for (final item in _items) {
      if (item.category.trim().isNotEmpty) cats.add(item.category.trim());
    }
    final list = cats.toList()..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return list;
  }

  List<ItemModel> filteredItems(SearchFilter filter) {
    final q = filter.query.trim().toLowerCase();
    return _items.where((item) {
      if (filter.roomId != null && item.roomId != filter.roomId) {
        return false;
      }
      if (filter.category != null &&
          filter.category!.isNotEmpty &&
          item.category.toLowerCase() != filter.category!.toLowerCase()) {
        return false;
      }
      if (filter.availability != AvailabilityFilter.all) {
        final borrowed = item.id != null && isItemBorrowed(item.id!);
        final overdue = item.id != null && isItemOverdue(item.id!);
        final available = availableQtyForItem(item) > 0;
        switch (filter.availability) {
          case AvailabilityFilter.available:
            if (!available) return false;
            break;
          case AvailabilityFilter.borrowed:
            if (!borrowed) return false;
            break;
          case AvailabilityFilter.overdue:
            if (!overdue) return false;
            break;
          case AvailabilityFilter.all:
            break;
        }
      }
      if (q.isEmpty) return true;
      final locationText = formatLocation(
        roomId: item.roomId,
        cupboardId: item.cupboardId,
        drawerId: item.drawerId,
      ).toLowerCase();
      return item.name.toLowerCase().contains(q) ||
          item.category.toLowerCase().contains(q) ||
          item.tags.toLowerCase().contains(q) ||
          item.description.toLowerCase().contains(q) ||
          locationText.contains(q);
    }).toList();
  }

  // ==================== ROOMS CRUD ====================

  Future<int> saveRoom({
    int? id,
    required String name,
    required String icon,
    required String colorHex,
    String notes = '',
  }) async {
    final now = DateTime.now();
    if (id == null) {
      final newId = await dbService.insertRoom(
        RoomModel(
          name: name.trim(),
          icon: icon,
          colorHex: colorHex,
          notes: notes.trim(),
          createdAt: now,
          updatedAt: now,
        ),
      );
      await reloadAll();
      return newId;
    } else {
      final existing = roomById(id);
      await dbService.updateRoom(
        RoomModel(
          id: id,
          name: name.trim(),
          icon: icon,
          colorHex: colorHex,
          notes: notes.trim(),
          createdAt: existing?.createdAt ?? now,
          updatedAt: now,
        ),
      );
      await reloadAll();
      return id;
    }
  }

  Future<void> deleteRoom(int roomId) async {
    final files = await dbService.deleteRoom(roomId);
    for (final name in files) {
      await photoService.deletePhotoFile(name);
    }
    await reloadAll();
  }

  // ==================== CUPBOARDS CRUD ====================

  Future<int> saveCupboard({
    int? id,
    required int roomId,
    required String name,
    String notes = '',
  }) async {
    final now = DateTime.now();
    if (id == null) {
      final newId = await dbService.insertCupboard(
        CupboardModel(
          roomId: roomId,
          name: name.trim(),
          notes: notes.trim(),
          createdAt: now,
          updatedAt: now,
        ),
      );
      await reloadAll();
      return newId;
    } else {
      final existing = cupboardById(id);
      await dbService.updateCupboard(
        CupboardModel(
          id: id,
          roomId: roomId,
          name: name.trim(),
          notes: notes.trim(),
          createdAt: existing?.createdAt ?? now,
          updatedAt: now,
        ),
      );
      await reloadAll();
      return id;
    }
  }

  Future<void> deleteCupboard(int cupboardId) async {
    final files = await dbService.deleteCupboard(cupboardId);
    for (final name in files) {
      await photoService.deletePhotoFile(name);
    }
    await reloadAll();
  }

  // ==================== DRAWERS CRUD ====================

  Future<int> saveDrawer({
    int? id,
    required int cupboardId,
    required String name,
    String notes = '',
  }) async {
    final now = DateTime.now();
    if (id == null) {
      final newId = await dbService.insertDrawer(
        DrawerModel(
          cupboardId: cupboardId,
          name: name.trim(),
          notes: notes.trim(),
          createdAt: now,
          updatedAt: now,
        ),
      );
      await reloadAll();
      return newId;
    } else {
      final existing = drawerById(id);
      await dbService.updateDrawer(
        DrawerModel(
          id: id,
          cupboardId: cupboardId,
          name: name.trim(),
          notes: notes.trim(),
          createdAt: existing?.createdAt ?? now,
          updatedAt: now,
        ),
      );
      await reloadAll();
      return id;
    }
  }

  Future<void> deleteDrawer(int drawerId) async {
    final files = await dbService.deleteDrawer(drawerId);
    for (final name in files) {
      await photoService.deletePhotoFile(name);
    }
    await reloadAll();
  }

  // ==================== STORAGE PHOTOS CRUD ====================

  Future<int> addStoragePhoto({
    required StorageRef ref,
    required String fileName,
    String caption = '',
  }) async {
    final id = await dbService.insertStoragePhoto(
      StoragePhotoModel(
        roomId: ref.roomId,
        cupboardId: ref.cupboardId,
        drawerId: ref.drawerId,
        fileName: fileName,
        caption: caption.trim(),
        createdAt: DateTime.now(),
      ),
    );
    await reloadAll();
    return id;
  }

  Future<void> updateStoragePhotoCaption(int id, String caption) async {
    await dbService.updateStoragePhotoCaption(id, caption.trim());
    await reloadAll();
  }

  Future<void> deleteStoragePhoto(int id) async {
    final fileName = await dbService.deleteStoragePhoto(id);
    if (fileName != null) {
      await photoService.deletePhotoFile(fileName);
    }
    await reloadAll();
  }

  // ==================== PHOTO MARKERS CRUD ====================

  Future<int> addPhotoMarker({
    required int photoId,
    int? itemId,
    required double xRatio,
    required double yRatio,
    required String label,
    String colorHex = '#E07A22',
  }) async {
    final id = await dbService.insertPhotoMarker(
      PhotoMarkerModel(
        photoId: photoId,
        itemId: itemId,
        xRatio: xRatio.clamp(0.0, 1.0),
        yRatio: yRatio.clamp(0.0, 1.0),
        label: label.trim(),
        colorHex: colorHex,
        createdAt: DateTime.now(),
      ),
    );
    await reloadAll();
    return id;
  }

  Future<void> updatePhotoMarker(PhotoMarkerModel marker) async {
    await dbService.updatePhotoMarker(marker);
    await reloadAll();
  }

  Future<void> deletePhotoMarker(int id) async {
    await dbService.deletePhotoMarker(id);
    await reloadAll();
  }

  // ==================== ITEMS CRUD ====================

  Future<int> saveItem({
    int? id,
    required int roomId,
    int? cupboardId,
    int? drawerId,
    required String name,
    required String category,
    required int quantity,
    required String tags,
    required String description,
    String? photoFileName,
    bool removePhoto = false,
  }) async {
    final now = DateTime.now();
    final normalizedTags = AppFormatters.normalizeTags(AppFormatters.parseTags(tags));
    if (id == null) {
      final newId = await dbService.insertItem(
        ItemModel(
          roomId: roomId,
          cupboardId: cupboardId,
          drawerId: drawerId,
          name: name.trim(),
          category: category.trim().isEmpty ? 'Other' : category.trim(),
          quantity: quantity < 1 ? 1 : quantity,
          tags: normalizedTags,
          description: description.trim(),
          photoFileName: photoFileName,
          createdAt: now,
          updatedAt: now,
        ),
      );
      await reloadAll();
      return newId;
    } else {
      final existing = itemById(id);
      String? finalPhoto = existing?.photoFileName;
      if (removePhoto) {
        if (existing?.photoFileName != null) {
          await photoService.deletePhotoFile(existing!.photoFileName);
        }
        finalPhoto = null;
      } else if (photoFileName != null && photoFileName != existing?.photoFileName) {
        if (existing?.photoFileName != null) {
          await photoService.deletePhotoFile(existing!.photoFileName);
        }
        finalPhoto = photoFileName;
      }

      await dbService.updateItem(
        ItemModel(
          id: id,
          roomId: roomId,
          cupboardId: cupboardId,
          drawerId: drawerId,
          name: name.trim(),
          category: category.trim().isEmpty ? 'Other' : category.trim(),
          quantity: quantity < 1 ? 1 : quantity,
          tags: normalizedTags,
          description: description.trim(),
          photoFileName: finalPhoto,
          createdAt: existing?.createdAt ?? now,
          updatedAt: now,
        ),
      );
      await reloadAll();
      return id;
    }
  }

  Future<void> moveItem({
    required ItemModel item,
    required StorageRef destination,
    String note = '',
    bool clearOldMarkers = true,
  }) async {
    if (item.id == null) return;
    final fromLoc = formatLocation(
      roomId: item.roomId,
      cupboardId: item.cupboardId,
      drawerId: item.drawerId,
    );
    final toLoc = formatLocation(
      roomId: destination.roomId,
      cupboardId: destination.cupboardId,
      drawerId: destination.drawerId,
    );
    await dbService.moveItem(
      itemId: item.id!,
      newRoomId: destination.roomId,
      newCupboardId: destination.cupboardId,
      newDrawerId: destination.drawerId,
      fromLocation: fromLoc,
      toLocation: toLoc,
      note: note.trim(),
      clearOldMarkers: clearOldMarkers,
    );
    await reloadAll();
  }

  Future<void> deleteItem(int itemId) async {
    final photoFile = await dbService.deleteItem(itemId);
    if (photoFile != null) {
      await photoService.deletePhotoFile(photoFile);
    }
    await reloadAll();
  }

  // ==================== BORROWERS CRUD ====================

  Future<int> saveBorrower({
    int? id,
    required String name,
    String phone = '',
    String relationship = '',
    String notes = '',
  }) async {
    final now = DateTime.now();
    if (id == null) {
      final newId = await dbService.insertBorrower(
        BorrowerModel(
          name: name.trim(),
          phone: phone.trim(),
          relationship: relationship.trim(),
          notes: notes.trim(),
          createdAt: now,
          updatedAt: now,
        ),
      );
      await reloadAll();
      return newId;
    } else {
      final existing = borrowerById(id);
      await dbService.updateBorrower(
        BorrowerModel(
          id: id,
          name: name.trim(),
          phone: phone.trim(),
          relationship: relationship.trim(),
          notes: notes.trim(),
          createdAt: existing?.createdAt ?? now,
          updatedAt: now,
        ),
      );
      await reloadAll();
      return id;
    }
  }

  Future<void> deleteBorrower(int borrowerId) async {
    await dbService.deleteBorrower(borrowerId);
    await reloadAll();
  }

  // ==================== LOANS CRUD ====================

  Future<int> lendItem({
    required int itemId,
    required int borrowerId,
    required int quantity,
    required DateTime borrowDate,
    DateTime? dueDate,
    String notes = '',
  }) async {
    final now = DateTime.now();
    final id = await dbService.insertLoanAtomic(
      LoanModel(
        itemId: itemId,
        borrowerId: borrowerId,
        quantity: quantity,
        borrowDate: borrowDate,
        dueDate: dueDate,
        notes: notes.trim(),
        createdAt: now,
        updatedAt: now,
      ),
    );
    await reloadAll();
    return id;
  }

  Future<void> markLoanReturned(int loanId, {DateTime? returnedDate}) async {
    await dbService.markLoanReturned(loanId, returnedDate ?? DateTime.now());
    await reloadAll();
  }

  Future<void> deleteLoan(int loanId) async {
    await dbService.deleteLoan(loanId);
    await reloadAll();
  }

  // ==================== BACKUP & RESTORE ====================

  Future<BackupInfo> createBackup() async {
    final info = await backupService.createBackup();
    _lastBackupAt = info.createdAt;
    await prefsService.setLastBackupAt(info.createdAt);
    notifyListeners();
    return info;
  }

  Future<BackupPreview> inspectBackup(String zipPath) =>
      backupService.inspectBackup(zipPath);

  Future<void> restoreBackup(String zipPath) async {
    await backupService.restoreBackup(zipPath);
    final dir = await photoService.getPhotosDir();
    _photosDirPath = dir.path;
    await reloadAll();
  }

  Future<List<BackupInfo>> listLocalBackups() => backupService.listLocalBackups();

  Future<void> deleteLocalBackup(String path) => backupService.deleteLocalBackup(path);

  Future<DatabaseHealth> checkDatabaseHealth() => dbService.verifyIntegrity();

  Future<int> totalPhotoStorageBytes() => photoService.totalStorageBytes();
}
