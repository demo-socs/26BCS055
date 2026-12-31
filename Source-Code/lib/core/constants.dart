import 'package:flutter/material.dart';

class PresetOption {
  const PresetOption({
    required this.key,
    required this.label,
    required this.icon,
    required this.color,
  });

  final String key;
  final String label;
  final IconData icon;
  final Color color;
}

abstract final class AppConstants {
  static const String appName = 'KeyKeeper';
  static const String dbFileName = 'keykeeper.db';
  static const int dbVersion = 1;
  static const String photosDirName = 'keykeeper_photos';
  static const String backupsDirName = 'keykeeper_backups';
  static const String backupFormatVersion = '1.0';

  static const List<PresetOption> roomIcons = [
    PresetOption(key: 'living', label: 'Living Room', icon: Icons.weekend_rounded, color: Color(0xFF0F5C6E)),
    PresetOption(key: 'bedroom', label: 'Bedroom', icon: Icons.bed_rounded, color: Color(0xFF5B5EA6)),
    PresetOption(key: 'kitchen', label: 'Kitchen', icon: Icons.kitchen_rounded, color: Color(0xFFBF6D28)),
    PresetOption(key: 'office', label: 'Study / Office', icon: Icons.desk_rounded, color: Color(0xFF2B7A5B)),
    PresetOption(key: 'bathroom', label: 'Bathroom', icon: Icons.bathtub_rounded, color: Color(0xFF1F7FA6)),
    PresetOption(key: 'garage', label: 'Garage / Shed', icon: Icons.garage_rounded, color: Color(0xFF5E6B73)),
    PresetOption(key: 'store', label: 'Storeroom', icon: Icons.inventory_2_rounded, color: Color(0xFF8C583A)),
    PresetOption(key: 'dining', label: 'Dining', icon: Icons.dining_rounded, color: Color(0xFF9C4D6B)),
    PresetOption(key: 'balcony', label: 'Balcony', icon: Icons.balcony_rounded, color: Color(0xFF3E8E5A)),
    PresetOption(key: 'hall', label: 'Hallway', icon: Icons.door_front_door_rounded, color: Color(0xFF4F6D7A)),
  ];

  static const List<String> roomColorHexes = [
    '#0F5C6E',
    '#2B7A5B',
    '#5B5EA6',
    '#BF6D28',
    '#9C4D6B',
    '#1F7FA6',
    '#8C583A',
    '#4A5866',
  ];

  static const List<String> markerColors = [
    '#E07A22',
    '#0F5C6E',
    '#C0392B',
    '#2E7D32',
    '#5B5EA6',
    '#B5487B',
  ];

  static const List<PresetOption> itemCategories = [
    PresetOption(key: 'Tools', label: 'Tools', icon: Icons.build_rounded, color: Color(0xFF4F6D7A)),
    PresetOption(key: 'Electronics', label: 'Electronics', icon: Icons.devices_other_rounded, color: Color(0xFF1F7FA6)),
    PresetOption(key: 'Documents', label: 'Documents', icon: Icons.description_rounded, color: Color(0xFF8C583A)),
    PresetOption(key: 'Keys', label: 'Keys & Locks', icon: Icons.vpn_key_rounded, color: Color(0xFFC98A2B)),
    PresetOption(key: 'Kitchen', label: 'Kitchen', icon: Icons.restaurant_rounded, color: Color(0xFFBF6D28)),
    PresetOption(key: 'Clothing', label: 'Clothing', icon: Icons.checkroom_rounded, color: Color(0xFF9C4D6B)),
    PresetOption(key: 'Medicine', label: 'First Aid', icon: Icons.medical_services_rounded, color: Color(0xFFC0392B)),
    PresetOption(key: 'Stationery', label: 'Stationery', icon: Icons.edit_rounded, color: Color(0xFF5B5EA6)),
    PresetOption(key: 'Household', label: 'Household', icon: Icons.home_repair_service_rounded, color: Color(0xFF2B7A5B)),
    PresetOption(key: 'Seasonal', label: 'Seasonal', icon: Icons.ac_unit_rounded, color: Color(0xFF3E8E5A)),
    PresetOption(key: 'Valuables', label: 'Valuables', icon: Icons.diamond_rounded, color: Color(0xFF7A4B94)),
    PresetOption(key: 'Other', label: 'Other', icon: Icons.category_rounded, color: Color(0xFF64748B)),
  ];

  static const List<String> suggestedTags = [
    'daily',
    'spare',
    'important',
    'fragile',
    'warranty',
    'heavy',
    'battery',
    'emergency',
    'seasonal',
    'travel',
    'kids',
    'charger',
  ];

  static IconData roomIconFor(String key) {
    for (final option in roomIcons) {
      if (option.key == key) return option.icon;
    }
    return Icons.meeting_room_rounded;
  }

  static PresetOption categoryOptionFor(String category) {
    final lower = category.trim().toLowerCase();
    for (final option in itemCategories) {
      if (option.key.toLowerCase() == lower || option.label.toLowerCase() == lower) {
        return option;
      }
    }
    return itemCategories.last;
  }

  static Color colorFromHex(String hex, [Color fallback = const Color(0xFF0F5C6E)]) {
    final cleaned = hex.replaceAll('#', '').trim();
    if (cleaned.length == 6) {
      final value = int.tryParse('FF$cleaned', radix: 16);
      if (value != null) return Color(value);
    } else if (cleaned.length == 8) {
      final value = int.tryParse(cleaned, radix: 16);
      if (value != null) return Color(value);
    }
    return fallback;
  }
}
