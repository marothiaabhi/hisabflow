import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../services/backup_service.dart';
import '../state/app_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  List<BackupFileInfo> _backups = [];
  bool _loading = true;
  bool _working = false;
  Timer? _countdownTimer;
  Duration _untilMidnight = BackupService.nextMidnightDuration();

  @override
  void initState() {
    super.initState();
    _scan();
    _countdownTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) {
        setState(() {
          _untilMidnight = BackupService.nextMidnightDuration();
        });
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  Future<void> _scan() async {
    setState(() => _loading = true);
    final list = await BackupService.listBackups();
    if (!mounted) return;
    setState(() {
      _backups = list;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final s = store.s;
    final accent = appAccentThemes[store.accentThemeIndex.clamp(0, 4)];
    final lastAt = store.lastAutoBackupAt;
    final fmt = DateFormat('dd MMM yyyy, hh:mm a');

    return Scaffold(
      appBar: AppBar(
        title: Text(s.t('Backup & Restore', 'बैकअप और रीस्टोर')),
        actions: [
          IconButton(
            tooltip: s.t('Rescan Device', 'फ़ोन दोबारा स्कैन करें'),
            onPressed: _scan,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          // Hero Backup Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [accent.primary, accent.primaryDark],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.backup_rounded,
                          color: Colors.white, size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.t('Local Safe Backup', 'फ़ोन में सुरक्षित बैकअप'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            s.t(
                              '${store.invoices.length} Bills • ${store.parties.length} Parties • ${store.items.length} Items',
                              '${store.invoices.length} बिल • ${store.parties.length} पार्टी • ${store.items.length} आइटम',
                            ),
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: accent.primaryDark,
                      ),
                      onPressed: _working ? null : () => _backupNow(store),
                      icon: const Icon(Icons.save_alt_rounded, size: 18),
                      label: Text(
                        _working
                            ? s.t('Saving...', 'सेव हो रहा...')
                            : s.t('Backup Now', 'अभी बैकअप लें'),
                      ),
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white54),
                      ),
                      onPressed: _working ? null : () => _pickFromDevice(store),
                      icon: const Icon(Icons.folder_open_rounded, size: 18),
                      label: Text(s.t('Restore File', 'फ़ाइल से रीस्टोर')),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Midnight Auto-Backup Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.schedule_rounded,
                          color: AppColors.success, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          s.t(
                            'Daily Auto-Backup (12:00 AM)',
                            'रोज़ रात 12:00 बजे ऑटो-बैकअप',
                          ),
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Switch(
                        value: store.autoBackupEnabled,
                        onChanged: (v) => store.setAutoBackupEnabled(v),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    store.autoBackupEnabled
                        ? s.t(
                            'Next midnight cycle in ${BackupService.formatCountdown(_untilMidnight)}. Also auto-catches up whenever you open or resume the app after midnight.',
                            'अगला ऑटो-बैकअप चक्र: ${BackupService.formatCountdown(_untilMidnight)} में। रात 12:00 बजे के बाद जब भी ऐप खुलेगा, बैकअप अपने-आप सेव हो जाएगा।',
                          )
                        : s.t(
                            'Auto-backup is paused. Enable to keep daily recovery snapshots.',
                            'ऑटो-बैकअप बंद है। रोज़ के सुरक्षित बैकअप के लिए इसे चालू करें।',
                          ),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                  if (lastAt != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.successLight,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.successBorder),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.check_circle_rounded,
                              size: 16, color: AppColors.success),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              s.t(
                                'Last auto-backup: ${fmt.format(lastAt)}',
                                'पिछला ऑटो-बैकअप: ${fmt.format(lastAt)}',
                              ),
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.success,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Text(
                    s.t('Keep last auto-backups:', 'कितने ऑटो-बैकअप रखें:'),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: [7, 15, 30].map((days) {
                      final selected = store.backupRetentionDays == days;
                      return ChoiceChip(
                        label: Text(s.t('$days files', '$days फ़ाइलें')),
                        selected: selected,
                        onSelected: (_) => store.setBackupRetentionDays(days),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Manual JSON Import / Export Tools
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.t('Quick Tools', 'अन्य विकल्प'),
                    style: const TextStyle(
                        fontSize: 14.5, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(text: store.exportBackupJson()),
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(s.copied)),
                            );
                          }
                        },
                        icon: const Icon(Icons.copy_rounded, size: 17),
                        label: Text(s.t('Copy JSON', 'JSON कॉपी')),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => _pasteRestoreDialog(context, store),
                        icon: const Icon(Icons.paste_rounded, size: 17),
                        label: Text(s.t('Paste JSON', 'JSON पेस्ट')),
                      ),
                      OutlinedButton.icon(
                        onPressed: _working ? null : () => _pickFromDevice(store),
                        icon: const Icon(Icons.upload_file_rounded, size: 17),
                        label: Text(
                            s.t('Open File Manager', 'फ़ाइल मैनेजर खोलें')),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          SectionHeader(
            title: s.t(
              'Saved Backup Files (${_backups.length})',
              'फ़ोन में मिले बैकअप (${_backups.length})',
            ),
          ),
          const SizedBox(height: 8),

          if (_loading)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_backups.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const Icon(Icons.folder_off_outlined,
                        size: 38, color: AppColors.textMuted),
                    const SizedBox(height: 8),
                    Text(
                      s.t('No backup files saved yet',
                          'अभी कोई बैकअप फ़ाइल नहीं मिली'),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      s.t(
                        'Tap "Backup Now" above to create your first file, or tap "Open File Manager" to pick a backup saved in Downloads/Drive.',
                        'पहली बैकअप फ़ाइल बनाने के लिए ऊपर "अभी बैकअप लें" दबाएँ या फ़ाइल मैनेजर से पुरानी फ़ाइल चुनें।',
                      ),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            ..._backups.map((info) {
              return Card(
                margin: const EdgeInsets.only(bottom: 9),
                clipBehavior: Clip.antiAlias,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: info.isAuto
                                  ? AppColors.successLight
                                  : accent.primaryLight,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              info.isAuto
                                  ? Icons.schedule_rounded
                                  : Icons.insert_drive_file_outlined,
                              size: 20,
                              color: info.isAuto
                                  ? AppColors.success
                                  : accent.primary,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  info.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    InfoPill(
                                      text: info.isAuto ? 'AUTO' : 'MANUAL',
                                      color: info.isAuto
                                          ? AppColors.success
                                          : accent.primary,
                                      bgColor: info.isAuto
                                          ? AppColors.successLight
                                          : accent.primaryLight,
                                    ),
                                    Text(
                                      '${info.formattedSize} • ${fmt.format(info.modifiedAt)}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${info.sourceLabel}: ${info.path}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          FilledButton.tonalIcon(
                            onPressed: () => _confirmRestoreFile(store, info),
                            icon: const Icon(Icons.restore_rounded, size: 16),
                            label: Text(s.t('Restore', 'रीस्टोर')),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            tooltip: s.t('Share', 'शेयर'),
                            onPressed: () => BackupService.shareBackup(info),
                            icon: const Icon(Icons.share_outlined, size: 19),
                          ),
                          IconButton(
                            tooltip: s.t('Delete', 'हटाएँ'),
                            onPressed: () async {
                              await BackupService.deleteBackupFile(info.path);
                              _scan();
                            },
                            icon: const Icon(Icons.delete_outline_rounded,
                                size: 19, color: AppColors.danger),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),

          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.primaryBorder),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.security_rounded,
                    color: AppColors.primary, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    s.t(
                      'Play-Safe Scoped Storage: KoraBill uses zero restricted storage permissions. Use "Share" to keep an extra copy in Google Drive or WhatsApp before changing phones.',
                      'Play-Safe स्टोरेज: कोराबिल कोई रिस्की स्टोरेज परमिशन नहीं लेता। फ़ोन बदलने से पहले "Share" से एक कॉपी Google Drive या WhatsApp पर सुरक्षित रखें।',
                    ),
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Future<void> _backupNow(AppStore store) async {
    setState(() => _working = true);
    final saved = await store.createManualBackup();
    if (!mounted) return;
    setState(() => _working = false);
    if (saved != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            store.s.t(
              'Backup saved: ${saved.name}',
              'बैकअप सेव हो गया: ${saved.name}',
            ),
          ),
        ),
      );
      _scan();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            store.s.t(
              'File write unavailable on this platform — use "Copy JSON" instead.',
              'इस डिवाइस पर फ़ाइल सेव उपलब्ध नहीं — "JSON कॉपी" का उपयोग करें।',
            ),
          ),
        ),
      );
    }
  }

  Future<void> _pickFromDevice(AppStore store) async {
    final picked = await BackupService.pickBackupFromDevice();
    if (!mounted || picked == null) return;
    final info = BackupService.inspectBackupJson(picked.jsonContent);
    if (info == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            store.s.t('Invalid backup JSON file.', 'अमान्य बैकअप JSON फ़ाइल।'),
          ),
        ),
      );
      return;
    }
    _showRestoreConfirmDialog(
      store,
      title: picked.fileName,
      meta: info,
      rawJson: picked.jsonContent,
    );
  }

  Future<void> _confirmRestoreFile(AppStore store, BackupFileInfo file) async {
    final raw = await BackupService.readBackupFile(file.path);
    if (!mounted || raw == null) return;
    final info = BackupService.inspectBackupJson(raw);
    if (info == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            store.s.t('Backup file is corrupted.', 'बैकअप फ़ाइल खराब है।'),
          ),
        ),
      );
      return;
    }
    _showRestoreConfirmDialog(
      store,
      title: file.name,
      meta: info,
      rawJson: raw,
    );
  }

  void _showRestoreConfirmDialog(
    AppStore store, {
    required String title,
    required Map<String, dynamic> meta,
    required String rawJson,
  }) {
    final s = store.s;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.t('Restore Backup?', 'बैकअप रीस्टोर करें?')),
        content: Text(
          s.t(
            '$title\n\nApp: ${meta['app']} v${meta['version']}\nBills: ${meta['bills']} • Parties: ${meta['parties']} • Items: ${meta['items']}\n\nCurrent workspace data will be replaced by this backup.',
            '$title\n\nऐप: ${meta['app']} v${meta['version']}\nबिल: ${meta['bills']} • पार्टी: ${meta['parties']} • आइटम: ${meta['items']}\n\nमौजूदा डेटा इस बैकअप से बदल जाएगा।',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () {
              final ok = store.restoreFromJson(rawJson);
              Navigator.pop(ctx);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    ok
                        ? s.t('Backup restored successfully!',
                            'बैकअप सफलतापूर्वक रीस्टोर हो गया!')
                        : s.t('Restore failed — invalid JSON.',
                            'रीस्टोर असफल — गलत JSON।'),
                  ),
                ),
              );
            },
            child: Text(s.t('Restore Now', 'अभी रीस्टोर करें')),
          ),
        ],
      ),
    );
  }

  void _pasteRestoreDialog(BuildContext context, AppStore store) {
    final ctrl = TextEditingController();
    final s = store.s;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.t('Restore JSON Backup', 'JSON बैकअप रीस्टोर')),
        content: TextField(
          controller: ctrl,
          maxLines: 6,
          decoration: const InputDecoration(hintText: 'Paste backup JSON here'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () {
              final ok = store.restoreFromJson(ctrl.text.trim());
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    ok
                        ? s.t('Backup restored!', 'बैकअप रीस्टोर हो गया!')
                        : s.t('Invalid JSON backup', 'गलत JSON बैकअप'),
                  ),
                ),
              );
            },
            child: Text(s.t('Restore', 'रीस्टोर')),
          ),
        ],
      ),
    );
  }
}
