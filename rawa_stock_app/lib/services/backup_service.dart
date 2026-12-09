import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sqflite/sqflite.dart';

import '../core/constants/app_strings.dart';
import '../database/database_helper.dart';
import '../models/backup_validation_result.dart';
import '../models/item_model.dart';

/// خطأ في النسخ الاحتياطي/الاستعادة برسالة عربية جاهزة للعرض.
class BackupException implements Exception {
  const BackupException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// خدمة النسخ الاحتياطي والاستعادة (SQLite backup & restore).
///
/// - تُغلق قاعدة البيانات قبل النسخ أو الاستبدال حتى تُكتب كل البيانات على
///   القرص، ثم تُفتح تلقائيًا عند أول استعلام لاحق.
/// - تتحقق من الملف قبل الاستعادة (الحجم، ترويسة SQLite، والجداول الخمسة).
/// - تحذف ملفات `-wal` و`-shm` و`-journal` القديمة قبل الاستبدال.
class BackupService {
  BackupService({
    DatabaseHelper? databaseHelper,
    Future<Directory> Function()? backupDirectoryProvider,
  })  : _database = databaseHelper ?? DatabaseHelper.instance,
        _backupDirectoryProvider =
            backupDirectoryProvider ?? getApplicationDocumentsDirectory;

  final DatabaseHelper _database;

  /// مجلد حفظ النسخ الاحتياطية (قابل للاستبدال في الاختبارات).
  final Future<Directory> Function() _backupDirectoryProvider;

  /// الجداول التي يجب أن تحتويها أي نسخة احتياطية صالحة.
  static const List<String> requiredTables = <String>[
    'items',
    'representatives',
    'inbound_transactions',
    'outbound_transactions',
    'app_settings',
  ];

  /// أصغر حجم مقبول لملف نسخة احتياطية (بايت).
  static const int minimumBackupBytes = 100;

  /// ترويسة ملف SQLite: `SQLite format 3\0`.
  static const List<int> sqliteHeader = <int>[
    0x53, 0x51, 0x4C, 0x69, 0x74, 0x65, 0x20, // "SQLite "
    0x66, 0x6F, 0x72, 0x6D, 0x61, 0x74, 0x20, 0x33, 0x00, // "format 3\0"
  ];

  /// اسم ملف النسخة الاحتياطية بصيغة `rawaa_warehouse_backup_YYYYMMDD_HHmmss.db`.
  static String backupFileName(DateTime moment) {
    String two(int value) => value.toString().padLeft(2, '0');
    return 'rawaa_warehouse_backup_${moment.year}${two(moment.month)}'
        '${two(moment.day)}_${two(moment.hour)}${two(moment.minute)}'
        '${two(moment.second)}.db';
  }

  // ---------------------------------------------------------------------------
  // 1) التحقق — Validation
  // ---------------------------------------------------------------------------

  /// يتحقق أن الملف نسخة احتياطية صالحة لهذا النظام.
  Future<BackupValidationResult> validateBackupFile(String filePath) async {
    final File file = File(filePath);
    if (!await file.exists()) {
      return const BackupValidationResult.invalid(
        AppStrings.backupFileNotFound,
      );
    }

    final int length = await file.length();
    if (length < minimumBackupBytes) {
      return const BackupValidationResult.invalid(
        AppStrings.backupFileTooSmall,
      );
    }

    if (!await _hasSqliteHeader(file)) {
      return const BackupValidationResult.invalid(
        AppStrings.backupFileNotSqlite,
      );
    }

    Database? candidate;
    try {
      candidate = await _database.openReadOnlyDatabase(filePath);
      final List<Map<String, Object?>> rows = await candidate.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table'",
      );
      final Set<String> names = rows
          .map((Map<String, Object?> row) => row['name']?.toString() ?? '')
          .toSet();
      final List<String> missing = requiredTables
          .where((String table) => !names.contains(table))
          .toList();

      if (missing.isNotEmpty) {
        return BackupValidationResult.invalid(
          '${AppStrings.backupMissingTables}: ${missing.join('، ')}',
          missingTables: missing,
        );
      }
    } catch (_) {
      return const BackupValidationResult.invalid(
        AppStrings.backupFileCorrupted,
      );
    } finally {
      await candidate?.close();
    }

    return const BackupValidationResult.valid();
  }

  Future<bool> _hasSqliteHeader(File file) async {
    RandomAccessFile? handle;
    try {
      handle = await file.open();
      final Uint8List header = await handle.read(sqliteHeader.length);
      if (header.length < sqliteHeader.length) {
        return false;
      }
      for (int i = 0; i < sqliteHeader.length; i++) {
        if (header[i] != sqliteHeader[i]) {
          return false;
        }
      }
      return true;
    } catch (_) {
      return false;
    } finally {
      await handle?.close();
    }
  }

  // ---------------------------------------------------------------------------
  // 2) إنشاء نسخة — Create backup
  // ---------------------------------------------------------------------------

  /// ينشئ ملف نسخة احتياطية ويعيده.
  ///
  /// يُغلق قاعدة البيانات أولًا حتى تُكتب كل التغييرات المعلّقة على القرص.
  Future<File> createBackupFile() async {
    final String databasePath = await _database.getDatabasePath();
    final File databaseFile = File(databasePath);
    if (!await databaseFile.exists()) {
      throw const BackupException(AppStrings.backupDatabaseMissing);
    }

    await _database.closeDatabase();

    try {
      final Directory directory = await _backupDirectoryProvider();
      if (!await directory.exists()) {
        await directory.create(recursive: true);
      }
      final File target = File(
        p.join(directory.path, backupFileName(DateTime.now())),
      );
      return await databaseFile.copy(target.path);
    } catch (error) {
      if (error is BackupException) {
        rethrow;
      }
      throw const BackupException(AppStrings.backupCreateFailed);
    }
  }

  // ---------------------------------------------------------------------------
  // 3) المشاركة — Share
  // ---------------------------------------------------------------------------

  /// ينشئ نسخة احتياطية ويفتح قائمة المشاركة (واتساب، Drive، ...).
  Future<void> shareBackup() async {
    final File backup = await createBackupFile();
    await SharePlus.instance.share(
      ShareParams(
        files: <XFile>[
          XFile(backup.path, mimeType: 'application/octet-stream'),
        ],
        subject: AppStrings.backupShareSubject,
        text: AppStrings.backupShareText,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 4) الحفظ في الجهاز — Save to device
  // ---------------------------------------------------------------------------

  /// ينشئ نسخة احتياطية ويحفظها في مكان يختاره المستخدم.
  ///
  /// يعيد المسار المحفوظ، أو `null` إذا ألغى المستخدم.
  Future<String?> saveBackupToDevice() async {
    final File backup = await createBackupFile();
    final Uint8List bytes = await backup.readAsBytes();

    final String? savedPath = await FilePicker.saveFile(
      dialogTitle: AppStrings.backupSaveDialogTitle,
      fileName: p.basename(backup.path),
      type: FileType.any,
      bytes: bytes,
    );
    if (savedPath == null || savedPath.isEmpty) {
      return null;
    }

    // بعض المنصات تُرجع المسار فقط دون كتابة البايتات؛ نضمن وجود الملف.
    final File saved = File(savedPath);
    final bool alreadyWritten =
        await saved.exists() && await saved.length() == bytes.length;
    if (!alreadyWritten && p.normalize(savedPath) != p.normalize(backup.path)) {
      await backup.copy(savedPath);
    }
    return savedPath;
  }

  // ---------------------------------------------------------------------------
  // 5) الاستعادة — Restore
  // ---------------------------------------------------------------------------

  /// يستعيد قاعدة البيانات من ملف نسخة احتياطية.
  ///
  /// يتحقق أولًا، ثم يغلق القاعدة، ويحذف الملفات الجانبية القديمة، ويستبدل
  /// الملف، ثم يفتح القاعدة ويجري استعلامًا للتأكد من سلامتها.
  Future<void> restoreFromBackupFile(String sourceFilePath) async {
    final BackupValidationResult validation =
        await validateBackupFile(sourceFilePath);
    if (!validation.isValid) {
      throw BackupException(validation.message ?? AppStrings.backupInvalidFile);
    }

    final String databasePath = await _database.getDatabasePath();
    await _database.closeDatabase();

    try {
      for (final String suffix in <String>['-wal', '-shm', '-journal']) {
        final File sidecar = File('$databasePath$suffix');
        if (await sidecar.exists()) {
          await sidecar.delete();
        }
      }

      if (p.normalize(sourceFilePath) != p.normalize(databasePath)) {
        await File(sourceFilePath).copy(databasePath);
      }

      // فتح القاعدة واستعلام بسيط للتأكد من أن الملف المستعاد يعمل.
      final Database database = await _database.database;
      await database.rawQuery(
        'SELECT COUNT(*) AS total FROM ${InventoryItem.table}',
      );
    } catch (error) {
      if (error is BackupException) {
        rethrow;
      }
      throw const BackupException(AppStrings.backupRestoreFailed);
    }
  }
}
