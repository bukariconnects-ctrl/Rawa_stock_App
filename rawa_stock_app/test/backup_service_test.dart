// اختبارات خدمة النسخ الاحتياطي والاستعادة (Phase 7 backup tests).
//
// تغطي: رفض الملفات غير الصالحة (غير موجود، ليس SQLite، ناقص الجداول)،
// وإنشاء نسخة من قاعدة ممتلئة ثم مسح البيانات واستعادتها بنجاح.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:rawa_stock_app/core/constants/app_strings.dart';
import 'package:rawa_stock_app/database/database_helper.dart';
import 'package:rawa_stock_app/models/backup_validation_result.dart';
import 'package:rawa_stock_app/models/inbound_transaction_model.dart';
import 'package:rawa_stock_app/models/item_model.dart';
import 'package:rawa_stock_app/models/representative_model.dart';
import 'package:rawa_stock_app/services/backup_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late String databasePath;
  late Directory backupDir;
  late BackupService service;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('rawaa_backup_test');
    databasePath = p.join(tempDir.path, 'rawaa_warehouse.db');
    backupDir = Directory(p.join(tempDir.path, 'backups'));

    await DatabaseHelper.configureForTesting(
      path: databasePath,
      factory: databaseFactoryFfi,
    );

    service = BackupService(
      databaseHelper: DatabaseHelper.instance,
      backupDirectoryProvider: () async => backupDir,
    );
  });

  tearDown(() async {
    await DatabaseHelper.resetConfiguration();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  /// ينشئ المخطط ويزرع بيانات تجريبية (مندوب + حركة وارد).
  Future<void> seedData() async {
    final DatabaseHelper helper = DatabaseHelper.instance;
    final List<InventoryItem> items = await helper.getAllItems();
    final InventoryItem receiptBooks = items.firstWhere(
      (InventoryItem item) => item.code == InventoryItem.receiptBooksCode,
    );

    await helper.insertRepresentative(
      Representative(name: 'مندوب النسخ', createdAt: DateTime(2026, 12, 1)),
    );

    await helper.insertInbound(
      InboundTransaction(
        itemId: receiptBooks.id ?? 0,
        bookQuantity: 4,
        deliveredBy: 'إدارة المخزن',
        receivedBy: 'أمين المخزن',
        transactionDate: DateTime(2026, 12, 9, 9, 30),
        dayName: 'الأربعاء',
        createdAt: DateTime(2026, 12, 9, 9, 31),
      ),
    );
  }

  test('يرفض ملفًا غير موجود', () async {
    final BackupValidationResult result = await service.validateBackupFile(
      p.join(tempDir.path, 'missing.db'),
    );

    expect(result.isValid, isFalse);
    expect(result.message, AppStrings.backupFileNotFound);
  });

  test('يرفض ملفًا ليس قاعدة بيانات SQLite', () async {
    final File file = File(p.join(tempDir.path, 'notes.db'));
    await file.writeAsString('هذا ملف نصي وليس قاعدة بيانات ' * 10);

    final BackupValidationResult result =
        await service.validateBackupFile(file.path);

    expect(result.isValid, isFalse);
    expect(result.message, AppStrings.backupFileNotSqlite);
  });

  test('يرفض ملفًا صغيرًا جدًا', () async {
    final File file = File(p.join(tempDir.path, 'tiny.db'));
    await file.writeAsBytes(<int>[0x53, 0x51, 0x4C]);

    final BackupValidationResult result =
        await service.validateBackupFile(file.path);

    expect(result.isValid, isFalse);
    expect(result.message, AppStrings.backupFileTooSmall);
  });

  test('يرفض قاعدة SQLite ناقصة الجداول', () async {
    final String partialPath = p.join(tempDir.path, 'partial.db');
    final Database partial = await databaseFactoryFfi.openDatabase(
      partialPath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (Database db, int version) async {
          await db.execute(
            'CREATE TABLE items (id INTEGER PRIMARY KEY, code TEXT)',
          );
        },
      ),
    );
    await partial.close();

    final BackupValidationResult result =
        await service.validateBackupFile(partialPath);

    expect(result.isValid, isFalse);
    expect(result.missingTables, contains('app_settings'));
    expect(result.missingTables, contains('inbound_transactions'));
    expect(result.message, contains(AppStrings.backupMissingTables));
  });

  test('يقبل نسخة احتياطية صالحة', () async {
    await seedData();
    final File backup = await service.createBackupFile();

    expect(await backup.exists(), isTrue);
    expect(p.basename(backup.path), startsWith('rawaa_warehouse_backup_'));
    expect(p.extension(backup.path), '.db');

    final BackupValidationResult result =
        await service.validateBackupFile(backup.path);
    expect(result.isValid, isTrue, reason: result.message);
  });

  test('ينشئ نسخة ثم يستعيدها بعد مسح البيانات', () async {
    await seedData();

    final File backup = await service.createBackupFile();
    expect(await backup.exists(), isTrue);

    // مسح كل البيانات من القاعدة الحالية.
    final DatabaseHelper helper = DatabaseHelper.instance;
    final Database db = await helper.database;
    await db.delete(InboundTransaction.table);
    await db.delete(Representative.table);

    expect((await helper.getInboundTransactions()), isEmpty);
    expect((await helper.getRepresentatives(activeOnly: false)), isEmpty);

    // الاستعادة من النسخة.
    await service.restoreFromBackupFile(backup.path);

    final List<InboundTransaction> inbound =
        await helper.getInboundTransactions();
    final List<Representative> representatives =
        await helper.getRepresentatives(activeOnly: false);

    expect(inbound.length, 1);
    expect(inbound.first.bookQuantity, 4);
    expect(inbound.first.deliveredBy, 'إدارة المخزن');
    expect(representatives.length, 1);
    expect(representatives.first.name, 'مندوب النسخ');
  });

  test('الاستعادة من ملف غير صالح ترمي خطأ عربيًا ولا تمسّ البيانات', () async {
    await seedData();

    final File invalid = File(p.join(tempDir.path, 'invalid.db'));
    await invalid.writeAsString('بيانات غير صالحة ' * 20);

    await expectLater(
      service.restoreFromBackupFile(invalid.path),
      throwsA(
        isA<BackupException>().having(
          (BackupException error) => error.message,
          'message',
          AppStrings.backupFileNotSqlite,
        ),
      ),
    );

    final List<InboundTransaction> inbound =
        await DatabaseHelper.instance.getInboundTransactions();
    expect(inbound.length, 1);
  });
}
