import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class BackupFileInfo {
  final String name;
  final String path;
  final int sizeBytes;
  final DateTime modifiedAt;
  final bool isAuto;
  final String sourceLabel;

  const BackupFileInfo({
    required this.name,
    required this.path,
    required this.sizeBytes,
    required this.modifiedAt,
    required this.isAuto,
    required this.sourceLabel,
  });

  String get formattedSize {
    if (sizeBytes < 1024) return '$sizeBytes B';
    if (sizeBytes < 1024 * 1024) {
      return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }
}

class PickedBackupResult {
  final String fileName;
  final String jsonContent;
  final String? savedPath;

  const PickedBackupResult({
    required this.fileName,
    required this.jsonContent,
    this.savedPath,
  });
}

/// 100% offline, Google Play Store / Scoped-Storage compliant backup engine.
/// Uses app-specific storage (no MANAGE_EXTERNAL_STORAGE required) and
/// Android's native Storage Access Framework (SAF) file picker for restore.
class BackupService {
  static const String folderName = 'KoraBill_Backups';
  static const String legacyFolderName = 'HisabFlow_Backups';

  /// Returns true if a daily 12:00 AM auto-backup is due based on calendar date.
  static bool shouldRunAutoBackup(DateTime? lastAutoBackupAt, {DateTime? now}) {
    final current = now ?? DateTime.now();
    if (lastAutoBackupAt == null) return true;
    final lastDay = DateTime(
      lastAutoBackupAt.year,
      lastAutoBackupAt.month,
      lastAutoBackupAt.day,
    );
    final today = DateTime(current.year, current.month, current.day);
    return today.isAfter(lastDay);
  }

  /// Duration until the next local 12:00 AM (00:00:00).
  static Duration nextMidnightDuration({DateTime? now}) {
    final current = now ?? DateTime.now();
    final nextMidnight = DateTime(current.year, current.month, current.day + 1);
    final diff = nextMidnight.difference(current);
    return diff.isNegative ? const Duration(seconds: 5) : diff;
  }

  /// Human-readable countdown like `04h 12m`.
  static String formatCountdown(Duration d) {
    final hours = d.inHours;
    final mins = d.inMinutes.remainder(60);
    return '${hours.toString().padLeft(2, '0')}h ${mins.toString().padLeft(2, '0')}m';
  }

  static String _buildFileName({required bool isAuto, DateTime? timestamp}) {
    final dt = timestamp ?? DateTime.now();
    String p2(int v) => v.toString().padLeft(2, '0');
    final stamp =
        '${dt.year}-${p2(dt.month)}-${p2(dt.day)}_${p2(dt.hour)}${p2(dt.minute)}${p2(dt.second)}';
    return isAuto
        ? 'KoraBill_AutoBackup_$stamp.json'
        : 'KoraBill_Backup_$stamp.json';
  }

  static Future<Directory?> _primaryBackupDir() async {
    if (kIsWeb) return null;
    try {
      // Prefer external app-specific directory on Android (visible under Android/data/com.korabill.app/files/KoraBill_Backups
      // without requiring restricted storage permissions).
      if (Platform.isAndroid) {
        final ext = await getExternalStorageDirectory();
        if (ext != null) {
          final dir = Directory('${ext.path}/$folderName');
          if (!await dir.exists()) await dir.create(recursive: true);
          return dir;
        }
      }
      final docs = await getApplicationDocumentsDirectory();
      final dir = Directory('${docs.path}/$folderName');
      if (!await dir.exists()) await dir.create(recursive: true);
      return dir;
    } catch (_) {
      return null;
    }
  }

  /// Candidate folders scanned on startup & in Backup Center (strictly read-safe).
  static Future<List<MapEntry<String, Directory>>> _candidateDirs() async {
    if (kIsWeb) return [];
    final dirs = <MapEntry<String, Directory>>[];
    final seen = <String>{};

    void add(String label, Directory d) {
      final norm = d.path;
      if (seen.add(norm)) dirs.add(MapEntry(label, d));
    }

    try {
      if (Platform.isAndroid) {
        final ext = await getExternalStorageDirectory();
        if (ext != null) {
          add('App Storage', Directory('${ext.path}/$folderName'));
          add('Legacy Backup', Directory('${ext.path}/$legacyFolderName'));
        }
      }
    } catch (_) {}

    try {
      final docs = await getApplicationDocumentsDirectory();
      add('Internal Docs', Directory('${docs.path}/$folderName'));
      add('Legacy Docs', Directory('${docs.path}/$legacyFolderName'));
    } catch (_) {}

    // Best-effort check of shared Download/KoraBill_Backups on older/permissive devices
    if (Platform.isAndroid) {
      add('Downloads', Directory('/storage/emulated/0/Download/$folderName'));
      add('Downloads (Legacy)', Directory('/storage/emulated/0/Download/$legacyFolderName'));
    }

    return dirs;
  }

  static Future<BackupFileInfo?> saveBackupFile(
    String jsonContent, {
    bool isAuto = false,
    int retentionDays = 15,
  }) async {
    if (kIsWeb) return null;
    try {
      final dir = await _primaryBackupDir();
      if (dir == null) return null;
      final fileName = _buildFileName(isAuto: isAuto);
      final file = File('${dir.path}/$fileName');
      await file.writeAsString(jsonContent, flush: true);

      // Best-effort mirror copy to Downloads/KoraBill_Backups if writable
      if (Platform.isAndroid) {
        try {
          final dl = Directory('/storage/emulated/0/Download/$folderName');
          if (!await dl.exists()) await dl.create(recursive: true);
          await File('${dl.path}/$fileName').writeAsString(jsonContent, flush: true);
        } catch (_) {
          // Expected on strict Android 11+ scoped storage — primary backup succeeded safely!
        }
      }

      if (isAuto) {
        await _pruneOldAutoBackups(dir, retentionDays);
      }

      final stat = await file.stat();
      return BackupFileInfo(
        name: fileName,
        path: file.path,
        sizeBytes: stat.size,
        modifiedAt: stat.modified,
        isAuto: isAuto,
        sourceLabel: 'App Storage',
      );
    } catch (_) {
      return null;
    }
  }

  static Future<void> _pruneOldAutoBackups(Directory dir, int keepCount) async {
    try {
      final safeKeep = keepCount.clamp(3, 60);
      final autoFiles = <FileSystemEntity>[];
      await for (final entity in dir.list(followLinks: false)) {
        if (entity is File) {
          final base = entity.path.split(Platform.pathSeparator).last;
          if (base.contains('AutoBackup') && base.endsWith('.json')) {
            autoFiles.add(entity);
          }
        }
      }
      if (autoFiles.length <= safeKeep) return;
      final withStats = <MapEntry<File, DateTime>>[];
      for (final f in autoFiles.whereType<File>()) {
        final s = await f.stat();
        withStats.add(MapEntry(f, s.modified));
      }
      withStats.sort((a, b) => b.value.compareTo(a.value));
      for (final entry in withStats.skip(safeKeep)) {
        try {
          await entry.key.delete();
        } catch (_) {}
      }
    } catch (_) {}
  }

  /// Scans all accessible backup folders and returns valid JSON backups newest-first.
  static Future<List<BackupFileInfo>> listBackups() async {
    if (kIsWeb) return [];
    final results = <BackupFileInfo>[];
    final seenPaths = <String>{};
    final candidates = await _candidateDirs();

    for (final entry in candidates) {
      final label = entry.key;
      final dir = entry.value;
      try {
        if (!await dir.exists()) continue;
        await for (final entity in dir.list(followLinks: false)) {
          if (entity is! File) continue;
          if (!entity.path.toLowerCase().endsWith('.json')) continue;
          if (!seenPaths.add(entity.path)) continue;
          final stat = await entity.stat();
          final name = entity.path.split(Platform.pathSeparator).last;
          if (stat.size <= 2) continue;
          results.add(
            BackupFileInfo(
              name: name,
              path: entity.path,
              sizeBytes: stat.size,
              modifiedAt: stat.modified,
              isAuto: name.toLowerCase().contains('autobackup'),
              sourceLabel: label,
            ),
          );
        }
      } catch (_) {
        // Ignore restricted folders safely under Android scoped storage.
      }
    }

    results.sort((a, b) => b.modifiedAt.compareTo(a.modifiedAt));
    return results;
  }

  static Future<String?> readBackupFile(String path) async {
    if (kIsWeb) return null;
    try {
      final file = File(path);
      if (!await file.exists()) return null;
      return await file.readAsString();
    } catch (_) {
      return null;
    }
  }

  static Future<bool> deleteBackupFile(String path) async {
    if (kIsWeb) return false;
    try {
      final file = File(path);
      if (!await file.exists()) return false;
      await file.delete();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Uses Android Storage Access Framework (SAF) — zero broad storage permission needed!
  static Future<PickedBackupResult?> pickBackupFromDevice() async {
    try {
      final picked = await FilePicker.pickFile(
        dialogTitle: 'Select KoraBill / HisabFlow Backup (.json)',
        type: FileType.custom,
        allowedExtensions: const ['json'],
      );
      if (picked == null) return null;
      final bytes = await picked.readAsBytes();
      final text = utf8.decode(bytes, allowMalformed: true);
      if (text.trim().isEmpty) return null;
      return PickedBackupResult(
        fileName: picked.name,
        jsonContent: text,
        savedPath: picked.path,
      );
    } catch (_) {
      return null;
    }
  }

  static Future<bool> shareBackup(BackupFileInfo info) async {
    if (kIsWeb) return false;
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(info.path, mimeType: 'application/json')],
          text: 'KoraBill Backup — ${info.name}',
          subject: info.name,
        ),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Basic sanity check that a JSON string looks like a KoraBill / HisabFlow backup.
  static Map<String, dynamic>? inspectBackupJson(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      if (decoded['profile'] == null &&
          decoded['invoices'] == null &&
          decoded['parties'] == null) {
        return null;
      }
      return {
        'app': (decoded['app'] ?? 'KoraBill').toString(),
        'version': (decoded['version'] ?? '?').toString(),
        'exportedAt': (decoded['exportedAt'] ?? '').toString(),
        'bills': (decoded['invoices'] as List?)?.length ?? 0,
        'parties': (decoded['parties'] as List?)?.length ?? 0,
        'items': (decoded['items'] as List?)?.length ?? 0,
      };
    } catch (_) {
      return null;
    }
  }
}
