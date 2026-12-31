import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../models/models.dart';
import '../providers/keykeeper_controller.dart';
import '../services/database_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/common_widgets.dart';

class SettingsBackupScreen extends StatefulWidget {
  const SettingsBackupScreen({super.key, required this.controller});

  final KeyKeeperController controller;

  @override
  State<SettingsBackupScreen> createState() => _SettingsBackupScreenState();
}

class _SettingsBackupScreenState extends State<SettingsBackupScreen> {
  List<BackupInfo> _backups = [];
  DatabaseHealth? _health;
  int _photoBytes = 0;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _loadDiagnostics();
  }

  Future<void> _loadDiagnostics() async {
    final backups = await widget.controller.listLocalBackups();
    final health = await widget.controller.checkDatabaseHealth();
    final photoBytes = await widget.controller.totalPhotoStorageBytes();
    if (mounted) {
      setState(() {
        _backups = backups;
        _health = health;
        _photoBytes = photoBytes;
      });
    }
  }

  Future<void> _createBackup({bool shareAfter = false}) async {
    setState(() => _busy = true);
    try {
      final info = await widget.controller.createBackup();
      await _loadDiagnostics();
      if (mounted) {
        AppSnackBar.show(
          context,
          'Backup saved (${AppFormatters.fileSize(info.sizeBytes)})',
        );
      }
      if (shareAfter) {
        await Share.shareXFiles(
          [XFile(info.filePath)],
          subject: 'KeyKeeper Offline Backup (${AppFormatters.date(info.createdAt)})',
        );
      }
    } catch (e) {
      if (mounted) AppSnackBar.show(context, 'Backup failed: $e', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickAndRestoreFile() async {
    try {
      final picked = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['zip'],
      );
      if (picked == null || picked.files.isEmpty) return;
      final path = picked.files.single.path;
      if (path == null) return;
      await _confirmAndRestore(path);
    } catch (e) {
      if (mounted) AppSnackBar.show(context, 'Could not open backup file: $e', isError: true);
    }
  }

  Future<void> _confirmAndRestore(String zipPath) async {
    setState(() => _busy = true);
    BackupPreview preview;
    try {
      preview = await widget.controller.inspectBackup(zipPath);
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        AppSnackBar.show(context, '$e', isError: true);
      }
      return;
    }
    setState(() => _busy = false);
    if (!mounted) return;

    final confirmed = await showConfirmDialog(
      context,
      title: 'Restore backup?',
      message:
          'Created: ${AppFormatters.dateTime(preview.createdAt)}\n'
          'Integrity: ${preview.checksumValid ? 'Verified OK' : 'Checksum warning!'}\n\n'
          'Contains:\n'
          '• ${preview.rooms} rooms, ${preview.cupboards} cupboards, ${preview.drawers} drawers\n'
          '• ${preview.items} items, ${preview.photos} private photos\n'
          '• ${preview.borrowers} borrowers, ${preview.loans} loan records\n\n'
          'Restoring will replace current app data.',
      confirmLabel: 'Restore Now',
      destructive: true,
    );
    if (!confirmed || !mounted) return;

    setState(() => _busy = true);
    try {
      await widget.controller.restoreBackup(zipPath);
      await _loadDiagnostics();
      if (mounted) AppSnackBar.show(context, 'Data and photos restored successfully');
    } catch (e) {
      if (mounted) AppSnackBar.show(context, 'Restore failed: $e', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final controller = widget.controller;
        final colors = Theme.of(context).colorScheme;
        final stats = controller.stats;

        return Scaffold(
          appBar: AppBar(title: const Text('Settings & Backup')),
          body: Stack(
            children: [
              ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
                children: [
                  // Privacy & Offline Guarantee banner
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: colors.primaryContainer.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.shield_outlined, color: colors.primary, size: 28),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '100% Offline & Private',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                  color: colors.onPrimaryContainer,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'All items, borrowers, and photos stay inside KeyKeeper\'s private device storage (.nomedia protected). Cloud auto-backup is disabled for privacy.',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  height: 1.35,
                                  color: colors.onPrimaryContainer.withValues(alpha: 0.85),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Appearance
                  const SectionHeader(title: 'Appearance'),
                  const SizedBox(height: 8),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Theme Mode', style: TextStyle(fontWeight: FontWeight.w600)),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: SegmentedButton<ThemeMode>(
                              segments: const [
                                ButtonSegment(value: ThemeMode.system, label: Text('System'), icon: Icon(Icons.brightness_auto_rounded, size: 16)),
                                ButtonSegment(value: ThemeMode.light, label: Text('Light'), icon: Icon(Icons.light_mode_rounded, size: 16)),
                                ButtonSegment(value: ThemeMode.dark, label: Text('Dark'), icon: Icon(Icons.dark_mode_rounded, size: 16)),
                              ],
                              selected: {controller.themeMode},
                              onSelectionChanged: (set) => controller.setThemeMode(set.first),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Default lending duration',
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
                              ),
                              DropdownButton<int>(
                                value: [3, 7, 14, 30].contains(controller.defaultLoanDays)
                                    ? controller.defaultLoanDays
                                    : 7,
                                items: const [
                                  DropdownMenuItem(value: 3, child: Text('3 days')),
                                  DropdownMenuItem(value: 7, child: Text('7 days')),
                                  DropdownMenuItem(value: 14, child: Text('14 days')),
                                  DropdownMenuItem(value: 30, child: Text('30 days')),
                                ],
                                onChanged: (v) {
                                  if (v != null) controller.setDefaultLoanDays(v);
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),

                  // Backup & Restore
                  const SectionHeader(title: 'Offline Backup & Restore'),
                  const SizedBox(height: 8),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            controller.lastBackupAt != null
                                ? 'Last backup: ${AppFormatters.dateTime(controller.lastBackupAt!)}'
                                : 'No backup created yet',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Exports all rooms, cupboards, drawers, items, photo markers, borrowers, loans, and private photos into a single verified .zip archive.',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: FilledButton.icon(
                                  onPressed: _busy ? null : () => _createBackup(shareAfter: false),
                                  icon: const Icon(Icons.save_rounded, size: 18),
                                  label: const Text('Save Backup'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _busy ? null : () => _createBackup(shareAfter: true),
                                  icon: const Icon(Icons.share_rounded, size: 18),
                                  label: const Text('Export ZIP'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: _busy ? null : _pickAndRestoreFile,
                              icon: const Icon(Icons.restore_rounded, size: 18),
                              label: const Text('Restore from Backup ZIP File'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  if (_backups.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    SectionHeader(title: 'Saved Local Backups (${_backups.length})'),
                    const SizedBox(height: 8),
                    ..._backups.map((b) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Card(
                          child: ListTile(
                            leading: Icon(Icons.folder_zip_rounded, color: colors.primary),
                            title: Text(
                              AppFormatters.dateTime(b.createdAt),
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                            ),
                            subtitle: Text(
                              '${b.itemCount} items • ${b.photoCount} photos • ${AppFormatters.fileSize(b.sizeBytes)}',
                            ),
                            trailing: PopupMenuButton<String>(
                              onSelected: (value) async {
                                if (value == 'restore') {
                                  await _confirmAndRestore(b.filePath);
                                } else if (value == 'share') {
                                  await Share.shareXFiles([XFile(b.filePath)]);
                                } else if (value == 'delete') {
                                  final ok = await showConfirmDialog(
                                    context,
                                    title: 'Delete backup file?',
                                    message: 'Remove ${b.fileName} from device storage?',
                                  );
                                  if (ok) {
                                    await controller.deleteLocalBackup(b.filePath);
                                    await _loadDiagnostics();
                                  }
                                }
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(value: 'restore', child: ListTile(dense: true, leading: Icon(Icons.restore), title: Text('Restore'))),
                                PopupMenuItem(value: 'share', child: ListTile(dense: true, leading: Icon(Icons.share), title: Text('Export / Share'))),
                                PopupMenuItem(value: 'delete', child: ListTile(dense: true, leading: Icon(Icons.delete_outline, color: Colors.red), title: Text('Delete', style: TextStyle(color: Colors.red)))),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ],

                  // Database safety & diagnostics
                  const SizedBox(height: 22),
                  const SectionHeader(title: 'Database Safety & Storage'),
                  const SizedBox(height: 8),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          _DiagRow(
                            label: 'SQLite Integrity',
                            value: _health?.ok == true ? 'OK (Verified)' : (_health?.integrityMessage ?? 'Checking...'),
                            valueColor: _health?.ok == true ? AppTheme.availableColor : colors.onSurfaceVariant,
                          ),
                          const Divider(height: 18),
                          _DiagRow(
                            label: 'Foreign Keys',
                            value: _health?.foreignKeysEnabled == true ? 'Enforced' : 'Off',
                          ),
                          const Divider(height: 18),
                          _DiagRow(
                            label: 'Journal Mode',
                            value: (_health?.journalMode ?? '-').toUpperCase(),
                          ),
                          const Divider(height: 18),
                          _DiagRow(
                            label: 'Database Size',
                            value: AppFormatters.fileSize(_health?.databaseSizeBytes ?? 0),
                          ),
                          const Divider(height: 18),
                          _DiagRow(
                            label: 'Private Photos Storage',
                            value: '${stats.photos} storage photos • ${AppFormatters.fileSize(_photoBytes)}',
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: _loadDiagnostics,
                              icon: const Icon(Icons.health_and_safety_outlined, size: 18),
                              label: const Text('Run Integrity Check'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              if (_busy)
                Container(
                  color: Colors.black38,
                  child: const Center(
                    child: Card(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircularProgressIndicator(),
                            SizedBox(height: 12),
                            Text('Working offline...'),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _DiagRow extends StatelessWidget {
  const _DiagRow({required this.label, required this.value, this.valueColor});

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}
