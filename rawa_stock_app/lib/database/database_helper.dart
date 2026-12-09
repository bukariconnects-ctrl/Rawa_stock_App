import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../core/utils/date_formatter.dart';
import '../models/app_settings_model.dart';
import '../models/inbound_transaction_model.dart';
import '../models/item_model.dart';
import '../models/outbound_transaction_model.dart';
import '../models/representative_model.dart';
import '../models/stock_summary_model.dart';
import 'validation_exception.dart';

/// مدير قاعدة البيانات المحلية + طبقة الوصول للبيانات (DatabaseHelper / DAO).
///
/// - Singleton واحد للتطبيق ([instance]).
/// - ينشئ الجداول والفهارس ويزرع العناصر الثلاثة والإعدادات الافتراضية.
/// - يوفّر كل استعلامات المرحلة الثانية (عناصر، إعدادات، مناديب،
///   وارد، منصرف مع التحقق الذكي، أرصدة، كشف مندوب).
///
/// كل الاستعلامات تستخدم معاملات مربوطة (`?` + `whereArgs`).
class DatabaseHelper {
  DatabaseHelper._();

  /// النسخة الوحيدة المستخدمة في التطبيق.
  static final DatabaseHelper instance = DatabaseHelper._();

  /// اسم ملف قاعدة البيانات.
  static const String databaseFileName = 'rawaa_warehouse.db';

  /// إصدار مخطط قاعدة البيانات.
  static const int databaseVersion = 1;

  /// هامش صغير لمقارنة الأرقام العشرية (floating point tolerance).
  static const double _epsilon = 0.000001;

  /// مسار مخصّص (للاختبارات أو النسخ الاحتياطي).
  static String? _pathOverride;

  /// مصنع قاعدة بيانات مخصّص (مثل `databaseFactoryFfi` في الاختبارات).
  static DatabaseFactory? _factoryOverride;

  Database? _database;

  DatabaseFactory get _factory => _factoryOverride ?? databaseFactory;

  /// يهيّئ المدير للاختبارات (قاعدة في الذاكرة أو مسار مؤقت).
  ///
  /// مثال:
  /// ```dart
  /// await DatabaseHelper.configureForTesting(
  ///   path: inMemoryDatabasePath,
  ///   factory: databaseFactoryFfi,
  /// );
  /// ```
  static Future<void> configureForTesting({
    String? path,
    DatabaseFactory? factory,
  }) async {
    await instance.closeDatabase();
    _pathOverride = path;
    _factoryOverride = factory;
  }

  /// يعيد الإعداد الافتراضي (قاعدة على القرص بالمصنع الافتراضي).
  static Future<void> resetConfiguration() async {
    await instance.closeDatabase();
    _pathOverride = null;
    _factoryOverride = null;
  }

  /// اتصال قاعدة البيانات (يُفتح عند أول استخدام).
  Future<Database> get database async {
    final Database? existing = _database;
    if (existing != null && existing.isOpen) {
      return existing;
    }
    final Database opened = await _openDatabase();
    _database = opened;
    return opened;
  }

  /// مسار ملف قاعدة البيانات (يُستخدم في النسخ الاحتياطي لاحقًا).
  Future<String> getDatabasePath() async {
    if (_pathOverride != null) {
      return _pathOverride!;
    }
    final String basePath = await _factory.getDatabasesPath();
    return p.join(basePath, databaseFileName);
  }

  /// إغلاق الاتصال (مطلوب قبل النسخ الاحتياطي/الاستعادة).
  Future<void> closeDatabase() async {
    final Database? db = _database;
    _database = null;
    if (db != null && db.isOpen) {
      await db.close();
    }
  }

  /// يفتح ملف قاعدة بيانات للقراءة فقط (للتحقق من النسخ الاحتياطية).
  ///
  /// لا يمسّ الاتصال الحالي ولا ينشئ ملفًا جديدًا؛ يُغلق دائمًا من المستدعي.
  Future<Database> openReadOnlyDatabase(String path) {
    return _factory.openDatabase(
      path,
      options: OpenDatabaseOptions(readOnly: true, singleInstance: false),
    );
  }

  Future<Database> _openDatabase() async {
    final String path = await getDatabasePath();
    return _factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: databaseVersion,
        onConfigure: _onConfigure,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      ),
    );
  }

  Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // لا توجد ترحيلات بعد (الإصدار 1). تُضاف هنا في المراحل القادمة.
  }

  // ---------------------------------------------------------------------------
  // إنشاء المخطط والزرع — Schema & seeding
  // ---------------------------------------------------------------------------

  Future<void> _onCreate(Database db, int version) async {
    // sqflite ينفّذ onCreate داخل معاملة بالفعل، ونستخدم Batch لضمان
    // تنفيذ الإنشاء والزرع كوحدة واحدة.
    final Batch batch = db.batch();

    batch.execute('''
      CREATE TABLE ${InventoryItem.table} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        code TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL,
        unit TEXT NOT NULL,
        min_stock_threshold REAL NOT NULL DEFAULT 0,
        sheets_per_book INTEGER NOT NULL DEFAULT 0
      )
    ''');

    batch.execute('''
      CREATE TABLE ${Representative.table} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        phone TEXT,
        route_or_vehicle TEXT,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL
      )
    ''');

    batch.execute('''
      CREATE TABLE ${InboundTransaction.table} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        item_id INTEGER NOT NULL,
        book_quantity INTEGER NOT NULL DEFAULT 0,
        cans_20l INTEGER NOT NULL DEFAULT 0,
        cans_15l INTEGER NOT NULL DEFAULT 0,
        total_liters REAL NOT NULL DEFAULT 0,
        delivered_by TEXT NOT NULL,
        received_by TEXT NOT NULL,
        notes TEXT,
        transaction_date TEXT NOT NULL,
        day_name TEXT NOT NULL,
        deliverer_signature BLOB,
        receiver_signature BLOB,
        created_at TEXT NOT NULL,
        FOREIGN KEY (item_id) REFERENCES ${InventoryItem.table} (id)
          ON DELETE RESTRICT
      )
    ''');

    batch.execute('''
      CREATE TABLE ${OutboundTransaction.table} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        item_id INTEGER NOT NULL,
        representative_id INTEGER NOT NULL,
        representative_name_snapshot TEXT NOT NULL,
        admin_order_number TEXT NOT NULL,
        serial_from INTEGER,
        serial_to INTEGER,
        book_quantity INTEGER NOT NULL DEFAULT 0,
        cans_20l INTEGER NOT NULL DEFAULT 0,
        cans_15l INTEGER NOT NULL DEFAULT 0,
        loose_liters REAL NOT NULL DEFAULT 0,
        total_liters REAL NOT NULL DEFAULT 0,
        delivered_by TEXT NOT NULL,
        notes TEXT,
        transaction_date TEXT NOT NULL,
        day_name TEXT NOT NULL,
        deliverer_signature BLOB,
        receiver_signature BLOB,
        created_at TEXT NOT NULL,
        FOREIGN KEY (item_id) REFERENCES ${InventoryItem.table} (id)
          ON DELETE RESTRICT,
        FOREIGN KEY (representative_id) REFERENCES ${Representative.table} (id)
          ON DELETE RESTRICT
      )
    ''');

    batch.execute('''
      CREATE TABLE ${AppSettings.table} (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        warehouse_keeper_name TEXT NOT NULL,
        default_keeper_signature BLOB,
        factory_name_ar TEXT NOT NULL,
        factory_branch_ar TEXT NOT NULL,
        factory_address_ar TEXT NOT NULL,
        factory_address_en TEXT NOT NULL,
        factory_phone TEXT NOT NULL,
        factory_mobile TEXT NOT NULL,
        factory_po_box TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    // الفهارس (indexes).
    batch.execute(
      'CREATE INDEX idx_inbound_item_id ON ${InboundTransaction.table} '
      '(item_id)',
    );
    batch.execute(
      'CREATE INDEX idx_inbound_transaction_date ON '
      '${InboundTransaction.table} (transaction_date)',
    );
    batch.execute(
      'CREATE INDEX idx_outbound_item_id ON ${OutboundTransaction.table} '
      '(item_id)',
    );
    batch.execute(
      'CREATE INDEX idx_outbound_representative_id ON '
      '${OutboundTransaction.table} (representative_id)',
    );
    batch.execute(
      'CREATE INDEX idx_outbound_transaction_date ON '
      '${OutboundTransaction.table} (transaction_date)',
    );
    batch.execute(
      'CREATE INDEX idx_outbound_serial_range ON '
      '${OutboundTransaction.table} (item_id, serial_from, serial_to)',
    );

    // زرع العناصر الثلاثة الثابتة.
    const List<InventoryItem> seedItems = <InventoryItem>[
      InventoryItem(
        code: InventoryItem.receiptBooksCode,
        name: 'دفاتر سندات قبض',
        unit: 'دفتر',
        minStockThreshold: 5,
        sheetsPerBook: 50,
      ),
      InventoryItem(
        code: InventoryItem.invoiceBooksCode,
        name: 'دفاتر فواتير بيع آجل',
        unit: 'دفتر',
        minStockThreshold: 5,
        sheetsPerBook: 50,
      ),
      InventoryItem(
        code: InventoryItem.petrolCode,
        name: 'بترول',
        unit: 'لتر',
        minStockThreshold: 100,
        sheetsPerBook: 0,
      ),
    ];
    for (final InventoryItem item in seedItems) {
      batch.insert(InventoryItem.table, item.toMap(includeId: false));
    }

    // صف الإعدادات الوحيد (id = 1) من ثوابت المصنع.
    batch.insert(AppSettings.table, AppSettings.defaults().toMap());

    await batch.commit(noResult: true);
  }

  // ---------------------------------------------------------------------------
  // العناصر والإعدادات — Items & settings
  // ---------------------------------------------------------------------------

  /// كل عناصر المخزن (3 عناصر).
  Future<List<InventoryItem>> getAllItems() async {
    final Database db = await database;
    final List<Map<String, Object?>> rows = await db.query(
      InventoryItem.table,
      orderBy: 'id ASC',
    );
    return rows.map(InventoryItem.fromMap).toList();
  }

  /// عنصر بالكود الثابت (`receipt_books` / `invoice_books` / `petrol`).
  Future<InventoryItem?> getItemByCode(String code) async {
    final Database db = await database;
    return _getItemByCode(db, code);
  }

  /// عنصر بالمعرّف.
  Future<InventoryItem?> getItemById(int id) async {
    final Database db = await database;
    return _getItemById(db, id);
  }

  /// تحديث الحد الأدنى للمخزون و/أو عدد صفحات الدفتر.
  Future<int> updateItemSettings(
    int itemId, {
    double? minThreshold,
    int? sheetsPerBook,
  }) async {
    final Map<String, Object?> values = <String, Object?>{};
    if (minThreshold != null) {
      values['min_stock_threshold'] = minThreshold;
    }
    if (sheetsPerBook != null) {
      values['sheets_per_book'] = sheetsPerBook;
    }
    if (values.isEmpty) {
      return 0;
    }
    final Database db = await database;
    return db.update(
      InventoryItem.table,
      values,
      where: 'id = ?',
      whereArgs: <Object?>[itemId],
    );
  }

  /// إعدادات التطبيق (صف واحد). ينشئ الصف الافتراضي إن كان مفقودًا.
  Future<AppSettings> getAppSettings() async {
    final Database db = await database;
    final List<Map<String, Object?>> rows = await db.query(
      AppSettings.table,
      where: 'id = ?',
      whereArgs: <Object?>[AppSettings.settingsId],
      limit: 1,
    );
    if (rows.isEmpty) {
      final AppSettings defaults = AppSettings.defaults();
      await db.insert(AppSettings.table, defaults.toMap());
      return defaults;
    }
    return AppSettings.fromMap(rows.first);
  }

  /// تحديث صف الإعدادات الوحيد (مع تحديث `updated_at` تلقائيًا).
  Future<int> updateAppSettings(AppSettings settings) async {
    final Database db = await database;
    final AppSettings updated = settings.copyWith(
      id: AppSettings.settingsId,
      updatedAt: DateTime.now(),
    );
    return db.update(
      AppSettings.table,
      updated.toMap(),
      where: 'id = ?',
      whereArgs: <Object?>[AppSettings.settingsId],
    );
  }

  // ---------------------------------------------------------------------------
  // المناديب — Representatives
  // ---------------------------------------------------------------------------

  /// إضافة مندوب جديد، ويعيد معرّفه.
  Future<int> insertRepresentative(Representative representative) async {
    final Database db = await database;
    return db.insert(
      Representative.table,
      representative.toMap(includeId: false),
    );
  }

  /// تحديث بيانات مندوب (يتطلب معرّفًا).
  Future<int> updateRepresentative(Representative representative) async {
    final int? id = representative.id;
    if (id == null) {
      throw ArgumentError('لا يمكن تحديث مندوب بدون معرّف.');
    }
    final Database db = await database;
    return db.update(
      Representative.table,
      representative.toMap(includeId: false),
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  /// قائمة المناديب مرتبة بالاسم (النشطون افتراضيًا).
  Future<List<Representative>> getRepresentatives({
    bool activeOnly = true,
  }) async {
    final Database db = await database;
    final List<Map<String, Object?>> rows = await db.query(
      Representative.table,
      where: activeOnly ? 'is_active = ?' : null,
      whereArgs: activeOnly ? <Object?>[1] : null,
      orderBy: 'name ASC',
    );
    return rows.map(Representative.fromMap).toList();
  }

  /// تفعيل أو تعطيل مندوب.
  Future<int> toggleRepresentativeActive(int id, bool isActive) async {
    final Database db = await database;
    return db.update(
      Representative.table,
      <String, Object?>{'is_active': isActive ? 1 : 0},
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  // ---------------------------------------------------------------------------
  // الوارد — Inbound
  // ---------------------------------------------------------------------------

  /// إضافة حركة وارد. للبترول يُعاد حساب `totalLiters` إجباريًا.
  Future<int> insertInbound(InboundTransaction transaction) async {
    final Database db = await database;
    final InventoryItem? item = await _getItemById(db, transaction.itemId);
    if (item == null) {
      throw ArgumentError('العنصر غير موجود (itemId: ${transaction.itemId}).');
    }
    final InboundTransaction normalized = item.isPetrol
        ? transaction.copyWith(
            totalLiters: _calculatePetrolLiters(
              cans20L: transaction.cans20L,
              cans15L: transaction.cans15L,
              looseLiters: 0,
            ),
          )
        : transaction.copyWith(totalLiters: 0);
    return db.insert(
      InboundTransaction.table,
      normalized.toMap(includeId: false),
    );
  }

  /// حركات الوارد مع تصفية اختيارية بالعنصر والفترة ونص البحث.
  Future<List<InboundTransaction>> getInboundTransactions({
    int? itemId,
    DateTime? fromDate,
    DateTime? toDate,
    String? searchQuery,
  }) async {
    final Database db = await database;
    final List<String> where = <String>[];
    final List<Object?> args = <Object?>[];

    if (itemId != null) {
      where.add('t.item_id = ?');
      args.add(itemId);
    }
    if (fromDate != null) {
      where.add('t.transaction_date >= ?');
      args.add(DateFormatter.toStorage(DateFormatter.startOfDay(fromDate)));
    }
    if (toDate != null) {
      where.add('t.transaction_date <= ?');
      args.add(DateFormatter.toStorage(DateFormatter.endOfDay(toDate)));
    }
    final String? query = searchQuery?.trim();
    if (query != null && query.isNotEmpty) {
      where.add(
        '(t.delivered_by LIKE ? OR t.received_by LIKE ? '
        "OR IFNULL(t.notes, '') LIKE ? OR i.name LIKE ?)",
      );
      final String like = '%$query%';
      args.addAll(<Object?>[like, like, like, like]);
    }

    final String whereClause =
        where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';
    final List<Map<String, Object?>> rows = await db.rawQuery(
      'SELECT t.*, i.name AS item_name, i.code AS item_code '
      'FROM ${InboundTransaction.table} t '
      'LEFT JOIN ${InventoryItem.table} i ON i.id = t.item_id '
      '$whereClause '
      'ORDER BY t.transaction_date DESC, t.id DESC',
      args,
    );
    return rows.map(InboundTransaction.fromMap).toList();
  }

  /// حركة وارد واحدة بالمعرّف.
  Future<InboundTransaction?> getInboundById(int id) async {
    final Database db = await database;
    final List<Map<String, Object?>> rows = await db.rawQuery(
      'SELECT t.*, i.name AS item_name, i.code AS item_code '
      'FROM ${InboundTransaction.table} t '
      'LEFT JOIN ${InventoryItem.table} i ON i.id = t.item_id '
      'WHERE t.id = ? LIMIT 1',
      <Object?>[id],
    );
    if (rows.isEmpty) {
      return null;
    }
    return InboundTransaction.fromMap(rows.first);
  }

  // ---------------------------------------------------------------------------
  // المنصرف: التحقق الذكي — Outbound validation
  // ---------------------------------------------------------------------------

  /// التحقق من نطاق أرقام دفاتر في المنصرف:
  /// - من رقم > 0 وإلى رقم >= من رقم.
  /// - دفاتر كاملة فقط (مضاعفات عدد صفحات الدفتر).
  /// - عدم تجاوز الرصيد المتاح.
  /// - عدم التداخل مع أي نطاق سابق لنفس العنصر.
  Future<SerialValidationResult> validateBookOutbound({
    required int itemId,
    required int serialFrom,
    required int serialTo,
  }) async {
    final Database db = await database;
    return _validateBookOutbound(
      db,
      itemId: itemId,
      serialFrom: serialFrom,
      serialTo: serialTo,
    );
  }

  Future<SerialValidationResult> _validateBookOutbound(
    DatabaseExecutor db, {
    required int itemId,
    required int serialFrom,
    required int serialTo,
  }) async {
    final InventoryItem? item = await _getItemById(db, itemId);
    if (item == null) {
      return const SerialValidationResult.invalid('العنصر غير موجود.');
    }
    if (item.sheetsPerBook <= 0) {
      return SerialValidationResult.invalid(
        'عدد صفحات الدفتر غير مضبوط للعنصر «${item.name}».',
      );
    }
    if (serialFrom <= 0 || serialTo < serialFrom) {
      return const SerialValidationResult.invalid(
        'نطاق الأرقام غير صالح: يجب أن يكون «من رقم» أكبر من صفر '
        'و«إلى رقم» أكبر من أو يساوي «من رقم».',
      );
    }

    final int sheetsPerBook = item.sheetsPerBook;
    final int totalSheets = serialTo - serialFrom + 1;
    if (totalSheets % sheetsPerBook != 0) {
      return SerialValidationResult.invalid(
        'النطاق ($serialFrom - $serialTo) يساوي $totalSheets صفحة، وهي لا '
        'تمثّل دفاتر كاملة ($sheetsPerBook صفحة لكل دفتر). '
        'لا يُسمح بالدفاتر الجزئية.',
      );
    }
    final int bookCount = totalSheets ~/ sheetsPerBook;

    // فحص التداخل مع نطاقات سابقة لنفس العنصر.
    final List<Map<String, Object?>> overlapRows = await db.query(
      OutboundTransaction.table,
      where: 'item_id = ? AND serial_from IS NOT NULL '
          'AND serial_to IS NOT NULL '
          'AND serial_from <= ? AND serial_to >= ?',
      whereArgs: <Object?>[itemId, serialTo, serialFrom],
      orderBy: 'serial_from ASC',
      limit: 1,
    );
    if (overlapRows.isNotEmpty) {
      final OutboundTransaction overlapping =
          OutboundTransaction.fromMap(overlapRows.first);
      return SerialValidationResult.invalid(
        'النطاق ($serialFrom - $serialTo) يتداخل مع نطاق سابق '
        '(${overlapping.serialFrom} - ${overlapping.serialTo}) '
        'صُرف للمندوب: ${overlapping.representativeNameSnapshot}.',
        calculatedBookCount: bookCount,
        overlappingTransaction: overlapping,
      );
    }

    final double available = await _availableQuantity(db, item);
    if (bookCount > available + _epsilon) {
      return SerialValidationResult.invalid(
        'الكمية المطلوبة ($bookCount دفتر) تتجاوز الرصيد المتاح '
        '(${_formatQuantity(available)} دفتر).',
        calculatedBookCount: bookCount,
      );
    }

    return SerialValidationResult.valid(bookCount: bookCount);
  }

  /// التحقق من كمية بترول في المنصرف:
  /// - القيم غير سالبة والإجمالي أكبر من صفر.
  /// - عدم تجاوز الرصيد المتاح (منع الرصيد السالب).
  Future<StockValidationResult> validatePetrolOutbound({
    required int cans20L,
    required int cans15L,
    required double looseLiters,
  }) async {
    final Database db = await database;
    return _validatePetrolOutbound(
      db,
      cans20L: cans20L,
      cans15L: cans15L,
      looseLiters: looseLiters,
    );
  }

  Future<StockValidationResult> _validatePetrolOutbound(
    DatabaseExecutor db, {
    required int cans20L,
    required int cans15L,
    required double looseLiters,
  }) async {
    if (cans20L < 0 || cans15L < 0 || looseLiters < 0) {
      return const StockValidationResult.invalid(
        'الكميات لا يمكن أن تكون سالبة.',
        requestedTotal: 0,
        availableTotal: 0,
      );
    }

    final InventoryItem? petrol = await _getItemByCode(
      db,
      InventoryItem.petrolCode,
    );
    if (petrol == null) {
      return const StockValidationResult.invalid(
        'عنصر البترول غير موجود في قاعدة البيانات.',
        requestedTotal: 0,
        availableTotal: 0,
      );
    }

    final double total = _calculatePetrolLiters(
      cans20L: cans20L,
      cans15L: cans15L,
      looseLiters: looseLiters,
    );
    final double available = await _availableQuantity(db, petrol);

    if (total <= 0) {
      return StockValidationResult.invalid(
        'يجب إدخال كمية بترول أكبر من صفر.',
        requestedTotal: total,
        availableTotal: available,
      );
    }
    if (total > available + _epsilon) {
      return StockValidationResult.invalid(
        'الكمية المطلوبة (${_formatQuantity(total)} لتر) تتجاوز الرصيد '
        'المتاح (${_formatQuantity(available)} لتر).',
        requestedTotal: total,
        availableTotal: available,
      );
    }

    return StockValidationResult.valid(
      requestedTotal: total,
      availableTotal: available,
    );
  }

  // ---------------------------------------------------------------------------
  // المنصرف — Outbound insert & queries
  // ---------------------------------------------------------------------------

  /// إضافة حركة منصرف.
  ///
  /// تُنفَّذ إعادة التحقق والإدخال داخل معاملة واحدة ([Database.transaction])
  /// حتى لا يمكن تجاوز الرصيد أو إدخال نطاق متداخل بين التحقق والإدخال.
  /// يرمي [OutboundValidationException] برسالة عربية عند الفشل.
  Future<int> insertOutbound(OutboundTransaction transaction) async {
    final Database db = await database;
    return db.transaction<int>((Transaction txn) async {
      final InventoryItem? item = await _getItemById(txn, transaction.itemId);
      if (item == null) {
        throw ArgumentError(
          'العنصر غير موجود (itemId: ${transaction.itemId}).',
        );
      }

      OutboundTransaction normalized;
      if (item.isPetrol) {
        final StockValidationResult result = await _validatePetrolOutbound(
          txn,
          cans20L: transaction.cans20L,
          cans15L: transaction.cans15L,
          looseLiters: transaction.looseLiters,
        );
        if (!result.isValid) {
          throw OutboundValidationException(
            result.errorMessage ?? 'كمية الصرف غير صالحة.',
          );
        }
        normalized = transaction.copyWith(
          serialFrom: null,
          serialTo: null,
          bookQuantity: 0,
          totalLiters: result.requestedTotal,
        );
      } else {
        final int? serialFrom = transaction.serialFrom;
        final int? serialTo = transaction.serialTo;
        if (serialFrom == null || serialTo == null) {
          throw const OutboundValidationException(
            'يجب إدخال نطاق أرقام الصفحات (من رقم - إلى رقم) لصرف الدفاتر.',
          );
        }
        final SerialValidationResult result = await _validateBookOutbound(
          txn,
          itemId: transaction.itemId,
          serialFrom: serialFrom,
          serialTo: serialTo,
        );
        if (!result.isValid) {
          throw OutboundValidationException(
            result.errorMessage ?? 'نطاق الدفاتر غير صالح.',
          );
        }
        normalized = transaction.copyWith(
          bookQuantity: result.calculatedBookCount,
          cans20L: 0,
          cans15L: 0,
          looseLiters: 0,
          totalLiters: 0,
        );
      }

      return txn.insert(
        OutboundTransaction.table,
        normalized.toMap(includeId: false),
      );
    });
  }

  /// حركات المنصرف مع تصفية اختيارية بالعنصر/المندوب/الفترة/البحث.
  Future<List<OutboundTransaction>> getOutboundTransactions({
    int? itemId,
    int? representativeId,
    DateTime? fromDate,
    DateTime? toDate,
    String? searchQuery,
  }) async {
    final Database db = await database;
    final List<String> where = <String>[];
    final List<Object?> args = <Object?>[];

    if (itemId != null) {
      where.add('t.item_id = ?');
      args.add(itemId);
    }
    if (representativeId != null) {
      where.add('t.representative_id = ?');
      args.add(representativeId);
    }
    if (fromDate != null) {
      where.add('t.transaction_date >= ?');
      args.add(DateFormatter.toStorage(DateFormatter.startOfDay(fromDate)));
    }
    if (toDate != null) {
      where.add('t.transaction_date <= ?');
      args.add(DateFormatter.toStorage(DateFormatter.endOfDay(toDate)));
    }
    final String? query = searchQuery?.trim();
    if (query != null && query.isNotEmpty) {
      where.add(
        '(t.representative_name_snapshot LIKE ? OR t.admin_order_number LIKE ? '
        "OR IFNULL(t.notes, '') LIKE ? OR i.name LIKE ?)",
      );
      final String like = '%$query%';
      args.addAll(<Object?>[like, like, like, like]);
    }

    final String whereClause =
        where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';
    final List<Map<String, Object?>> rows = await db.rawQuery(
      'SELECT t.*, i.name AS item_name, i.code AS item_code '
      'FROM ${OutboundTransaction.table} t '
      'LEFT JOIN ${InventoryItem.table} i ON i.id = t.item_id '
      '$whereClause '
      'ORDER BY t.transaction_date DESC, t.id DESC',
      args,
    );
    return rows.map(OutboundTransaction.fromMap).toList();
  }

  /// حركة منصرف واحدة بالمعرّف.
  Future<OutboundTransaction?> getOutboundById(int id) async {
    final Database db = await database;
    final List<Map<String, Object?>> rows = await db.rawQuery(
      'SELECT t.*, i.name AS item_name, i.code AS item_code '
      'FROM ${OutboundTransaction.table} t '
      'LEFT JOIN ${InventoryItem.table} i ON i.id = t.item_id '
      'WHERE t.id = ? LIMIT 1',
      <Object?>[id],
    );
    if (rows.isEmpty) {
      return null;
    }
    return OutboundTransaction.fromMap(rows.first);
  }

  // ---------------------------------------------------------------------------
  // الأرصدة وكشف المندوب — Stock summaries & representative statement
  // ---------------------------------------------------------------------------

  /// ملخّص أرصدة العناصر الثلاثة (للوحة التحكم لاحقًا).
  Future<List<ItemStockSummary>> getAllStockSummaries() async {
    final Database db = await database;
    final List<InventoryItem> items = await _getAllItems(db);
    final List<ItemStockSummary> summaries = <ItemStockSummary>[];
    for (final InventoryItem item in items) {
      summaries.add(await _buildStockSummary(db, item));
    }
    return summaries;
  }

  /// تفصيل رصيد البترول بالدبب واللترات.
  Future<PetrolStockDetail> getPetrolStockDetail() async {
    final Database db = await database;
    final InventoryItem? petrol = await _getItemByCode(
      db,
      InventoryItem.petrolCode,
    );
    if (petrol == null) {
      throw StateError('عنصر البترول غير موجود في قاعدة البيانات.');
    }
    final int itemId = petrol.id!;

    final List<Map<String, Object?>> inboundRows = await db.rawQuery(
      'SELECT IFNULL(SUM(cans_20l), 0) AS cans20, '
      'IFNULL(SUM(cans_15l), 0) AS cans15, '
      'IFNULL(SUM(total_liters), 0) AS liters '
      'FROM ${InboundTransaction.table} WHERE item_id = ?',
      <Object?>[itemId],
    );
    final List<Map<String, Object?>> outboundRows = await db.rawQuery(
      'SELECT IFNULL(SUM(cans_20l), 0) AS cans20, '
      'IFNULL(SUM(cans_15l), 0) AS cans15, '
      'IFNULL(SUM(loose_liters), 0) AS loose, '
      'IFNULL(SUM(total_liters), 0) AS liters '
      'FROM ${OutboundTransaction.table} WHERE item_id = ?',
      <Object?>[itemId],
    );

    final Map<String, Object?> inbound = inboundRows.first;
    final Map<String, Object?> outbound = outboundRows.first;
    final double totalInbound = _asDouble(inbound['liters']);
    final double totalOutbound = _asDouble(outbound['liters']);

    return PetrolStockDetail(
      inboundCans20L: (inbound['cans20'] as int?) ?? 0,
      inboundCans15L: (inbound['cans15'] as int?) ?? 0,
      totalInboundLiters: totalInbound,
      outboundCans20L: (outbound['cans20'] as int?) ?? 0,
      outboundCans15L: (outbound['cans15'] as int?) ?? 0,
      outboundLooseLiters: _asDouble(outbound['loose']),
      totalOutboundLiters: totalOutbound,
      remainingLiters: totalInbound - totalOutbound,
    );
  }

  /// كشف حركة مندوب (كل حركات المنصرف الخاصة به مع تصفية تاريخية اختيارية).
  Future<List<OutboundTransaction>> getRepresentativeStatement(
    int representativeId, {
    DateTime? fromDate,
    DateTime? toDate,
  }) async {
    return getOutboundTransactions(
      representativeId: representativeId,
      fromDate: fromDate,
      toDate: toDate,
    );
  }

  // ---------------------------------------------------------------------------
  // دوال مساعدة داخلية — Internal helpers
  // ---------------------------------------------------------------------------

  Future<InventoryItem?> _getItemById(DatabaseExecutor db, int id) async {
    final List<Map<String, Object?>> rows = await db.query(
      InventoryItem.table,
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return InventoryItem.fromMap(rows.first);
  }

  Future<InventoryItem?> _getItemByCode(
    DatabaseExecutor db,
    String code,
  ) async {
    final List<Map<String, Object?>> rows = await db.query(
      InventoryItem.table,
      where: 'code = ?',
      whereArgs: <Object?>[code],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return InventoryItem.fromMap(rows.first);
  }

  Future<List<InventoryItem>> _getAllItems(DatabaseExecutor db) async {
    final List<Map<String, Object?>> rows = await db.query(
      InventoryItem.table,
      orderBy: 'id ASC',
    );
    return rows.map(InventoryItem.fromMap).toList();
  }

  /// إجمالي عمود رقمي لحركة عنصر معيّن (اسم الجدول/العمود من ثوابت داخلية).
  Future<double> _sumColumn(
    DatabaseExecutor db,
    String table,
    String column,
    int itemId,
  ) async {
    final List<Map<String, Object?>> rows = await db.rawQuery(
      'SELECT IFNULL(SUM($column), 0) AS total FROM $table WHERE item_id = ?',
      <Object?>[itemId],
    );
    return _asDouble(rows.first['total']);
  }

  /// الرصيد المتاح للعنصر (دفاتر أو لترات حسب النوع).
  Future<double> _availableQuantity(
    DatabaseExecutor db,
    InventoryItem item,
  ) async {
    final int itemId = item.id!;
    if (item.isPetrol) {
      final double inbound = await _sumColumn(
        db,
        InboundTransaction.table,
        'total_liters',
        itemId,
      );
      final double outbound = await _sumColumn(
        db,
        OutboundTransaction.table,
        'total_liters',
        itemId,
      );
      return inbound - outbound;
    }
    final double inbound = await _sumColumn(
      db,
      InboundTransaction.table,
      'book_quantity',
      itemId,
    );
    final double outbound = await _sumColumn(
      db,
      OutboundTransaction.table,
      'book_quantity',
      itemId,
    );
    return inbound - outbound;
  }

  /// يبني ملخّص رصيد عنصر واحد من الحركات.
  Future<ItemStockSummary> _buildStockSummary(
    DatabaseExecutor db,
    InventoryItem item,
  ) async {
    final int itemId = item.id!;
    final String column = item.isPetrol ? 'total_liters' : 'book_quantity';
    final double totalInbound = await _sumColumn(
      db,
      InboundTransaction.table,
      column,
      itemId,
    );
    final double totalOutbound = await _sumColumn(
      db,
      OutboundTransaction.table,
      column,
      itemId,
    );
    final double remaining = totalInbound - totalOutbound;
    return ItemStockSummary(
      item: item,
      totalInbound: totalInbound,
      totalOutbound: totalOutbound,
      remainingBalance: remaining,
      isLowStock: remaining <= item.minStockThreshold + _epsilon,
    );
  }

  /// إجمالي لترات البترول: 20×الدبب + 15×الدبب + اللترات المباشرة.
  static double _calculatePetrolLiters({
    required int cans20L,
    required int cans15L,
    required double looseLiters,
  }) {
    return (cans20L * InventoryItem.can20Liters) +
        (cans15L * InventoryItem.can15Liters) +
        looseLiters;
  }

  static double _asDouble(Object? value) {
    if (value is num) {
      return value.toDouble();
    }
    return 0;
  }

  /// ينسّق الكمية للعرض: بدون كسور عند الأعداد الصحيحة.
  static String _formatQuantity(double value) {
    if ((value - value.roundToDouble()).abs() < _epsilon) {
      return value.round().toString();
    }
    return value.toStringAsFixed(2);
  }
}
