import '../utils/formatters.dart';

enum StorageKind { room, cupboard, drawer }

enum AvailabilityFilter { all, available, borrowed, overdue }

class RoomModel {
  const RoomModel({
    this.id,
    required this.name,
    this.icon = 'living',
    this.colorHex = '#0F5C6E',
    this.notes = '',
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final String name;
  final String icon;
  final String colorHex;
  final String notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  RoomModel copyWith({
    int? id,
    String? name,
    String? icon,
    String? colorHex,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return RoomModel(
      id: id ?? this.id,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      colorHex: colorHex ?? this.colorHex,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'icon': icon,
        'color_hex': colorHex,
        'notes': notes,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  factory RoomModel.fromMap(Map<String, Object?> map) => RoomModel(
        id: map['id'] as int?,
        name: (map['name'] as String?) ?? '',
        icon: (map['icon'] as String?) ?? 'living',
        colorHex: (map['color_hex'] as String?) ?? '#0F5C6E',
        notes: (map['notes'] as String?) ?? '',
        createdAt: DateTime.tryParse((map['created_at'] as String?) ?? '') ?? DateTime.now(),
        updatedAt: DateTime.tryParse((map['updated_at'] as String?) ?? '') ?? DateTime.now(),
      );
}

class CupboardModel {
  const CupboardModel({
    this.id,
    required this.roomId,
    required this.name,
    this.notes = '',
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final int roomId;
  final String name;
  final String notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  CupboardModel copyWith({
    int? id,
    int? roomId,
    String? name,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return CupboardModel(
      id: id ?? this.id,
      roomId: roomId ?? this.roomId,
      name: name ?? this.name,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'room_id': roomId,
        'name': name,
        'notes': notes,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  factory CupboardModel.fromMap(Map<String, Object?> map) => CupboardModel(
        id: map['id'] as int?,
        roomId: map['room_id'] as int,
        name: (map['name'] as String?) ?? '',
        notes: (map['notes'] as String?) ?? '',
        createdAt: DateTime.tryParse((map['created_at'] as String?) ?? '') ?? DateTime.now(),
        updatedAt: DateTime.tryParse((map['updated_at'] as String?) ?? '') ?? DateTime.now(),
      );
}

class DrawerModel {
  const DrawerModel({
    this.id,
    required this.cupboardId,
    required this.name,
    this.notes = '',
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final int cupboardId;
  final String name;
  final String notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  DrawerModel copyWith({
    int? id,
    int? cupboardId,
    String? name,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return DrawerModel(
      id: id ?? this.id,
      cupboardId: cupboardId ?? this.cupboardId,
      name: name ?? this.name,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'cupboard_id': cupboardId,
        'name': name,
        'notes': notes,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  factory DrawerModel.fromMap(Map<String, Object?> map) => DrawerModel(
        id: map['id'] as int?,
        cupboardId: map['cupboard_id'] as int,
        name: (map['name'] as String?) ?? '',
        notes: (map['notes'] as String?) ?? '',
        createdAt: DateTime.tryParse((map['created_at'] as String?) ?? '') ?? DateTime.now(),
        updatedAt: DateTime.tryParse((map['updated_at'] as String?) ?? '') ?? DateTime.now(),
      );
}

class StoragePhotoModel {
  const StoragePhotoModel({
    this.id,
    required this.roomId,
    this.cupboardId,
    this.drawerId,
    required this.fileName,
    this.caption = '',
    required this.createdAt,
  });

  final int? id;
  final int roomId;
  final int? cupboardId;
  final int? drawerId;
  final String fileName;
  final String caption;
  final DateTime createdAt;

  StorageKind get scopeKind {
    if (drawerId != null) return StorageKind.drawer;
    if (cupboardId != null) return StorageKind.cupboard;
    return StorageKind.room;
  }

  StoragePhotoModel copyWith({
    int? id,
    int? roomId,
    int? cupboardId,
    int? drawerId,
    String? fileName,
    String? caption,
    DateTime? createdAt,
  }) {
    return StoragePhotoModel(
      id: id ?? this.id,
      roomId: roomId ?? this.roomId,
      cupboardId: cupboardId ?? this.cupboardId,
      drawerId: drawerId ?? this.drawerId,
      fileName: fileName ?? this.fileName,
      caption: caption ?? this.caption,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'room_id': roomId,
        'cupboard_id': cupboardId,
        'drawer_id': drawerId,
        'file_name': fileName,
        'caption': caption,
        'created_at': createdAt.toIso8601String(),
      };

  factory StoragePhotoModel.fromMap(Map<String, Object?> map) => StoragePhotoModel(
        id: map['id'] as int?,
        roomId: map['room_id'] as int,
        cupboardId: map['cupboard_id'] as int?,
        drawerId: map['drawer_id'] as int?,
        fileName: (map['file_name'] as String?) ?? '',
        caption: (map['caption'] as String?) ?? '',
        createdAt: DateTime.tryParse((map['created_at'] as String?) ?? '') ?? DateTime.now(),
      );
}

class PhotoMarkerModel {
  const PhotoMarkerModel({
    this.id,
    required this.photoId,
    this.itemId,
    required this.xRatio,
    required this.yRatio,
    required this.label,
    this.colorHex = '#E07A22',
    required this.createdAt,
  });

  final int? id;
  final int photoId;
  final int? itemId;
  final double xRatio;
  final double yRatio;
  final String label;
  final String colorHex;
  final DateTime createdAt;

  PhotoMarkerModel copyWith({
    int? id,
    int? photoId,
    int? itemId,
    bool clearItem = false,
    double? xRatio,
    double? yRatio,
    String? label,
    String? colorHex,
    DateTime? createdAt,
  }) {
    return PhotoMarkerModel(
      id: id ?? this.id,
      photoId: photoId ?? this.photoId,
      itemId: clearItem ? null : (itemId ?? this.itemId),
      xRatio: xRatio ?? this.xRatio,
      yRatio: yRatio ?? this.yRatio,
      label: label ?? this.label,
      colorHex: colorHex ?? this.colorHex,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'photo_id': photoId,
        'item_id': itemId,
        'x_ratio': xRatio,
        'y_ratio': yRatio,
        'label': label,
        'color_hex': colorHex,
        'created_at': createdAt.toIso8601String(),
      };

  factory PhotoMarkerModel.fromMap(Map<String, Object?> map) => PhotoMarkerModel(
        id: map['id'] as int?,
        photoId: map['photo_id'] as int,
        itemId: map['item_id'] as int?,
        xRatio: (map['x_ratio'] as num?)?.toDouble() ?? 0.5,
        yRatio: (map['y_ratio'] as num?)?.toDouble() ?? 0.5,
        label: (map['label'] as String?) ?? '',
        colorHex: (map['color_hex'] as String?) ?? '#E07A22',
        createdAt: DateTime.tryParse((map['created_at'] as String?) ?? '') ?? DateTime.now(),
      );
}

class ItemModel {
  const ItemModel({
    this.id,
    required this.roomId,
    this.cupboardId,
    this.drawerId,
    required this.name,
    this.category = 'Other',
    this.quantity = 1,
    this.tags = '',
    this.description = '',
    this.photoFileName,
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final int roomId;
  final int? cupboardId;
  final int? drawerId;
  final String name;
  final String category;
  final int quantity;
  final String tags;
  final String description;
  final String? photoFileName;
  final DateTime createdAt;
  final DateTime updatedAt;

  List<String> get tagList => AppFormatters.parseTags(tags);

  ItemModel copyWith({
    int? id,
    int? roomId,
    int? cupboardId,
    bool clearCupboard = false,
    int? drawerId,
    bool clearDrawer = false,
    String? name,
    String? category,
    int? quantity,
    String? tags,
    String? description,
    String? photoFileName,
    bool clearPhoto = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ItemModel(
      id: id ?? this.id,
      roomId: roomId ?? this.roomId,
      cupboardId: clearCupboard ? null : (cupboardId ?? this.cupboardId),
      drawerId: clearDrawer ? null : (drawerId ?? this.drawerId),
      name: name ?? this.name,
      category: category ?? this.category,
      quantity: quantity ?? this.quantity,
      tags: tags ?? this.tags,
      description: description ?? this.description,
      photoFileName: clearPhoto ? null : (photoFileName ?? this.photoFileName),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'room_id': roomId,
        'cupboard_id': cupboardId,
        'drawer_id': drawerId,
        'name': name,
        'category': category,
        'quantity': quantity,
        'tags': tags,
        'description': description,
        'photo_file_name': photoFileName,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  factory ItemModel.fromMap(Map<String, Object?> map) => ItemModel(
        id: map['id'] as int?,
        roomId: map['room_id'] as int,
        cupboardId: map['cupboard_id'] as int?,
        drawerId: map['drawer_id'] as int?,
        name: (map['name'] as String?) ?? '',
        category: (map['category'] as String?) ?? 'Other',
        quantity: (map['quantity'] as int?) ?? 1,
        tags: (map['tags'] as String?) ?? '',
        description: (map['description'] as String?) ?? '',
        photoFileName: map['photo_file_name'] as String?,
        createdAt: DateTime.tryParse((map['created_at'] as String?) ?? '') ?? DateTime.now(),
        updatedAt: DateTime.tryParse((map['updated_at'] as String?) ?? '') ?? DateTime.now(),
      );
}

class BorrowerModel {
  const BorrowerModel({
    this.id,
    required this.name,
    this.phone = '',
    this.relationship = '',
    this.notes = '',
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final String name;
  final String phone;
  final String relationship;
  final String notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  BorrowerModel copyWith({
    int? id,
    String? name,
    String? phone,
    String? relationship,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return BorrowerModel(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      relationship: relationship ?? this.relationship,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'phone': phone,
        'relationship': relationship,
        'notes': notes,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  factory BorrowerModel.fromMap(Map<String, Object?> map) => BorrowerModel(
        id: map['id'] as int?,
        name: (map['name'] as String?) ?? '',
        phone: (map['phone'] as String?) ?? '',
        relationship: (map['relationship'] as String?) ?? '',
        notes: (map['notes'] as String?) ?? '',
        createdAt: DateTime.tryParse((map['created_at'] as String?) ?? '') ?? DateTime.now(),
        updatedAt: DateTime.tryParse((map['updated_at'] as String?) ?? '') ?? DateTime.now(),
      );
}

class LoanModel {
  const LoanModel({
    this.id,
    required this.itemId,
    required this.borrowerId,
    this.quantity = 1,
    required this.borrowDate,
    this.dueDate,
    this.returnedDate,
    this.notes = '',
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final int itemId;
  final int borrowerId;
  final int quantity;
  final DateTime borrowDate;
  final DateTime? dueDate;
  final DateTime? returnedDate;
  final String notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isReturned => returnedDate != null;
  bool get isActive => returnedDate == null;

  bool isOverdue({DateTime? now}) {
    if (isReturned || dueDate == null) return false;
    final today = AppFormatters.dateOnly(now ?? DateTime.now());
    final due = AppFormatters.dateOnly(dueDate!);
    return due.isBefore(today);
  }

  LoanModel copyWith({
    int? id,
    int? itemId,
    int? borrowerId,
    int? quantity,
    DateTime? borrowDate,
    DateTime? dueDate,
    bool clearDueDate = false,
    DateTime? returnedDate,
    bool clearReturnedDate = false,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return LoanModel(
      id: id ?? this.id,
      itemId: itemId ?? this.itemId,
      borrowerId: borrowerId ?? this.borrowerId,
      quantity: quantity ?? this.quantity,
      borrowDate: borrowDate ?? this.borrowDate,
      dueDate: clearDueDate ? null : (dueDate ?? this.dueDate),
      returnedDate: clearReturnedDate ? null : (returnedDate ?? this.returnedDate),
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'item_id': itemId,
        'borrower_id': borrowerId,
        'quantity': quantity,
        'borrow_date': borrowDate.toIso8601String(),
        'due_date': dueDate?.toIso8601String(),
        'returned_date': returnedDate?.toIso8601String(),
        'notes': notes,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  factory LoanModel.fromMap(Map<String, Object?> map) => LoanModel(
        id: map['id'] as int?,
        itemId: map['item_id'] as int,
        borrowerId: map['borrower_id'] as int,
        quantity: (map['quantity'] as int?) ?? 1,
        borrowDate: DateTime.tryParse((map['borrow_date'] as String?) ?? '') ?? DateTime.now(),
        dueDate: map['due_date'] == null ? null : DateTime.tryParse(map['due_date'] as String),
        returnedDate: map['returned_date'] == null ? null : DateTime.tryParse(map['returned_date'] as String),
        notes: (map['notes'] as String?) ?? '',
        createdAt: DateTime.tryParse((map['created_at'] as String?) ?? '') ?? DateTime.now(),
        updatedAt: DateTime.tryParse((map['updated_at'] as String?) ?? '') ?? DateTime.now(),
      );
}

class MoveHistoryModel {
  const MoveHistoryModel({
    this.id,
    required this.itemId,
    required this.fromLocation,
    required this.toLocation,
    required this.movedAt,
    this.note = '',
  });

  final int? id;
  final int itemId;
  final String fromLocation;
  final String toLocation;
  final DateTime movedAt;
  final String note;

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'item_id': itemId,
        'from_location': fromLocation,
        'to_location': toLocation,
        'moved_at': movedAt.toIso8601String(),
        'note': note,
      };

  factory MoveHistoryModel.fromMap(Map<String, Object?> map) => MoveHistoryModel(
        id: map['id'] as int?,
        itemId: map['item_id'] as int,
        fromLocation: (map['from_location'] as String?) ?? '',
        toLocation: (map['to_location'] as String?) ?? '',
        movedAt: DateTime.tryParse((map['moved_at'] as String?) ?? '') ?? DateTime.now(),
        note: (map['note'] as String?) ?? '',
      );
}

class StorageRef {
  const StorageRef({
    required this.roomId,
    this.cupboardId,
    this.drawerId,
  });

  final int roomId;
  final int? cupboardId;
  final int? drawerId;

  StorageKind get kind {
    if (drawerId != null) return StorageKind.drawer;
    if (cupboardId != null) return StorageKind.cupboard;
    return StorageKind.room;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StorageRef &&
          runtimeType == other.runtimeType &&
          roomId == other.roomId &&
          cupboardId == other.cupboardId &&
          drawerId == other.drawerId;

  @override
  int get hashCode => Object.hash(roomId, cupboardId, drawerId);
}

class SearchFilter {
  const SearchFilter({
    this.query = '',
    this.roomId,
    this.category,
    this.availability = AvailabilityFilter.all,
  });

  final String query;
  final int? roomId;
  final String? category;
  final AvailabilityFilter availability;

  int get activeFilterCount {
    int count = 0;
    if (roomId != null) count++;
    if (category != null && category!.isNotEmpty) count++;
    if (availability != AvailabilityFilter.all) count++;
    return count;
  }

  bool get hasAny => query.trim().isNotEmpty || activeFilterCount > 0;

  SearchFilter copyWith({
    String? query,
    int? roomId,
    bool clearRoom = false,
    String? category,
    bool clearCategory = false,
    AvailabilityFilter? availability,
  }) {
    return SearchFilter(
      query: query ?? this.query,
      roomId: clearRoom ? null : (roomId ?? this.roomId),
      category: clearCategory ? null : (category ?? this.category),
      availability: availability ?? this.availability,
    );
  }
}

class DashboardStats {
  const DashboardStats({
    this.rooms = 0,
    this.cupboards = 0,
    this.drawers = 0,
    this.items = 0,
    this.totalQuantity = 0,
    this.borrowedItems = 0,
    this.overdueLoans = 0,
    this.photos = 0,
    this.borrowers = 0,
  });

  final int rooms;
  final int cupboards;
  final int drawers;
  final int items;
  final int totalQuantity;
  final int borrowedItems;
  final int overdueLoans;
  final int photos;
  final int borrowers;
}

class BackupInfo {
  const BackupInfo({
    required this.filePath,
    required this.fileName,
    required this.createdAt,
    required this.sizeBytes,
    this.roomCount = 0,
    this.itemCount = 0,
    this.photoCount = 0,
  });

  final String filePath;
  final String fileName;
  final DateTime createdAt;
  final int sizeBytes;
  final int roomCount;
  final int itemCount;
  final int photoCount;
}

class BackupPreview {
  const BackupPreview({
    required this.filePath,
    required this.formatVersion,
    required this.createdAt,
    required this.rooms,
    required this.cupboards,
    required this.drawers,
    required this.items,
    required this.photos,
    required this.borrowers,
    required this.loans,
    required this.checksumValid,
  });

  final String filePath;
  final String formatVersion;
  final DateTime createdAt;
  final int rooms;
  final int cupboards;
  final int drawers;
  final int items;
  final int photos;
  final int borrowers;
  final int loans;
  final bool checksumValid;
}
