import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';

part 'app_database.g.dart';

// Test comment to force regeneration

class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  IntColumn get parentId => integer().nullable().references(Categories, #id)();
}

@TableIndex(name: 'idx_products_designation', columns: {#designation})
@TableIndex(name: 'idx_products_brand', columns: {#brand})
class Products extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get ref => text().unique()();
  TextColumn get barcode => text().nullable()();
  TextColumn get qrCode => text().nullable()();
  IntColumn get categoryId =>
      integer().nullable().references(Categories, #id)();
  TextColumn get designation => text()();
  TextColumn get brand => text()();
  TextColumn get model => text()();
  TextColumn get color => text().nullable()();
  TextColumn get specs => text().nullable()();
  RealColumn get purchasePriceHt => real()();
  RealColumn get salePriceTtc => real()();
  RealColumn get marginPct => real()();
  IntColumn get qtyStock => integer()();
  IntColumn get thresholdAlert => integer()();
  TextColumn get supplierIds => text().nullable()();
  DateTimeColumn get entryDate => dateTime()();
  TextColumn get status => text()();
  IntColumn get isPublic => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

class ProductImages extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get productId => integer().references(Products, #id)();
  TextColumn get path => text()();
  IntColumn get orderIndex => integer()();
}

class ProductSerialNumbers extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get productId => integer().references(Products, #id)();
  TextColumn get serialOrImei => text()();
  DateTimeColumn get soldAt => dateTime().nullable()();
}

class StockMovements extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get productId => integer().references(Products, #id)();
  TextColumn get type => text()();
  IntColumn get qty => integer()();
  TextColumn get reason => text().nullable()();
  TextColumn get refDoc => text().nullable()();
  IntColumn get userId => integer().references(Users, #id)();
  DateTimeColumn get createdAt => dateTime()();
}

class InventoryCounts extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get productId => integer().references(Products, #id)();
  IntColumn get countedQty => integer()();
  IntColumn get systemQty => integer()();
  IntColumn get diff => integer()();
  DateTimeColumn get date => dateTime()();
  IntColumn get userId => integer().references(Users, #id)();
}

@TableIndex(name: 'idx_clients_name', columns: {#name})
class Clients extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get phone => text().nullable()();
  TextColumn get email => text().nullable()();
  TextColumn get address => text().nullable()();
  TextColumn get nifCni => text().nullable()();
  IntColumn get loyaltyPoints => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

class Suppliers extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get phone => text().nullable()();
  TextColumn get email => text().nullable()();
  TextColumn get address => text().nullable()();
  TextColumn get paymentTerms => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

class Employees extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get phone => text().nullable()();
  TextColumn get email => text().nullable()();
  TextColumn get position => text()();
  DateTimeColumn get hireDate => dateTime()();
  RealColumn get salary => real().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

class Users extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get employeeId => integer().references(Employees, #id)();
  TextColumn get login => text().unique()();
  TextColumn get passwordHash => text()();
  TextColumn get role => text()();
  IntColumn get isActive => integer().withDefault(const Constant(1))();
  DateTimeColumn get lastLogin => dateTime().nullable()();
  DateTimeColumn get inactiveUntil => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

class Sales extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get invoiceNumber => text().unique()();
  IntColumn get clientId => integer().nullable().references(Clients, #id)();
  IntColumn get userId => integer().references(Users, #id)();
  RealColumn get totalTtc => real()();
  RealColumn get totalHt => real()();
  RealColumn get tvaAmount => real()();
  RealColumn get discountValue => real().withDefault(const Constant(0))();
  TextColumn get discountType => text().withDefault(const Constant('pct'))();
  TextColumn get paymentMode => text()();
  TextColumn get status => text()();
  DateTimeColumn get createdAt => dateTime()();
}

class SaleItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get saleId => integer().references(Sales, #id)();
  IntColumn get productId => integer().references(Products, #id)();
  IntColumn get qty => integer()();
  RealColumn get unitPrice => real()();
  RealColumn get total => real()();
  RealColumn get discount => real().withDefault(const Constant(0))();
}

/// Split payments for a sale (multi-payment).
class SalePayments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get saleId => integer().references(Sales, #id)();
  TextColumn get mode => text()(); // especes, mtn_momo, orange_money, virement, credit
  RealColumn get amount => real()(); // TTC amount for this mode
  DateTimeColumn get createdAt => dateTime()();
}

/// Returns / SAV cases (a return can be linked to a sale/invoice).
class ReturnCases extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get saleId => integer().nullable().references(Sales, #id)();
  TextColumn get invoiceNumber => text().nullable()(); // cached for quick lookup
  TextColumn get status => text()(); // requested, approved, rejected
  TextColumn get reason => text().nullable()();
  RealColumn get refundAmount => real().withDefault(const Constant(0))();
  IntColumn get userId => integer().references(Users, #id)();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

class ReturnItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get returnCaseId => integer().references(ReturnCases, #id)();
  IntColumn get productId => integer().references(Products, #id)();
  IntColumn get qty => integer()();
  RealColumn get unitPrice => real()();
  RealColumn get total => real()();
}

class CreditSales extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get saleId => integer().references(Sales, #id)();
  DateTimeColumn get dueDate => dateTime()();
  RealColumn get amountDue => real()();
  DateTimeColumn get reminderSentAt => dateTime().nullable()();
}

class CashSessions extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get openedAt => dateTime()();
  DateTimeColumn get closedAt => dateTime().nullable()();
  RealColumn get openingBalance => real()();
  RealColumn get closingBalance => real().nullable()();
  IntColumn get userId => integer().references(Users, #id)();
  TextColumn get status => text()();
}

class CashMovements extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get sessionId => integer().references(CashSessions, #id)();
  TextColumn get type => text()();
  RealColumn get amount => real()();
  TextColumn get reason => text().nullable()();
  TextColumn get ref => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
}

class SecurityQuestions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get userId => integer().references(Users, #id)();
  TextColumn get question => text()();
  TextColumn get answer => text()();
}

class DailyReportLog extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get reportDate => dateTime()();
  TextColumn get pdfPath => text().nullable()();
  DateTimeColumn get emailSentAt => dateTime().nullable()();
  DateTimeColumn get driveSyncedAt => dateTime().nullable()();
  TextColumn get status => text()();
}

class AuditLog extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get userId => integer().references(Users, #id)();
  TextColumn get action => text()();
  TextColumn get entityType => text()();
  TextColumn get entityId => text().nullable()();
  TextColumn get details => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
}

class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

/// Promotions / codes promo
class Promotions extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get code => text()();
  TextColumn get type => text()(); // pct, fixed
  RealColumn get value => real()();
  DateTimeColumn get startDate => dateTime()();
  DateTimeColumn get endDate => dateTime()();
  IntColumn get active => integer().withDefault(const Constant(1))();
  DateTimeColumn get createdAt => dateTime()();
}

/// Loyalty transactions (earn/redeem)
class LoyaltyTransactions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get clientId => integer().references(Clients, #id)();
  TextColumn get type => text()(); // earn, redeem
  IntColumn get points => integer()();
  RealColumn get amount => real().withDefault(const Constant(0))();
  IntColumn get saleId => integer().nullable().references(Sales, #id)();
  DateTimeColumn get createdAt => dateTime()();
}

/// Commandes fournisseurs
class PurchaseOrders extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get supplierId => integer().references(Suppliers, #id)();
  TextColumn get status => text()(); // draft, sent, partial, received
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get receivedAt => dateTime().nullable()();
  IntColumn get userId => integer().references(Users, #id)();
}

class PurchaseOrderItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get orderId => integer().references(PurchaseOrders, #id)();
  IntColumn get productId => integer().references(Products, #id)();
  IntColumn get qtyOrdered => integer()();
  IntColumn get qtyReceived => integer().withDefault(const Constant(0))();
  RealColumn get unitPriceHt => real()();
}

/// Dépenses
class Expenses extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get category => text()();
  RealColumn get amount => real()();
  DateTimeColumn get date => dateTime()();
  TextColumn get reason => text().nullable()();
  IntColumn get userId => integer().references(Users, #id)();
  DateTimeColumn get createdAt => dateTime()();
}

/// Entrepôts / boutiques
class Warehouses extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get address => text().nullable()();
  IntColumn get isDefault => integer().withDefault(const Constant(0))();
}

/// Business identity / legal profile used by receipts (singleton row: id=1).
class BusinessProfiles extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get shopName => text()();
  TextColumn get ownerName => text()();
  TextColumn get phone => text()();
  TextColumn get email => text().nullable()();
  TextColumn get address => text()();
  TextColumn get country => text()();

  // Legal identifiers (optional depending on country)
  TextColumn get taxNumber => text().nullable()(); // NIU/NIF or Tax ID
  TextColumn get businessRegistrationNumber => text().nullable()(); // RCCM
  TextColumn get vatNumber => text().nullable()();

  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

@DriftDatabase(
  tables: [
    Categories,
    Products,
    ProductImages,
    ProductSerialNumbers,
    StockMovements,
    InventoryCounts,
    Clients,
    Suppliers,
    Employees,
    Users,
    Sales,
    SaleItems,
    SalePayments,
    ReturnCases,
    ReturnItems,
    CreditSales,
    CashSessions,
    CashMovements,
    AuditLog,
    Settings,
    SecurityQuestions,
    DailyReportLog,
    Promotions,
    LoyaltyTransactions,
    PurchaseOrders,
    PurchaseOrderItems,
    Expenses,
    Warehouses,
    BusinessProfiles,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase({required String path})
    : super(NativeDatabase.createInBackground(File(path)));

  @override
  int get schemaVersion => 12;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async {
      await m.createAll();
      await _seedCategories();
      await _seedDefaultWarehouse();
    },
    onUpgrade: (Migrator m, int from, int to) async {
      if (from < 2) {
        await m.addColumn(products, products.categoryId);
      }
      if (from < 3) {
        await m.createTable(promotions);
        await m.createTable(loyaltyTransactions);
        await m.createTable(purchaseOrders);
        await m.createTable(purchaseOrderItems);
        await m.createTable(expenses);
        await m.createTable(warehouses);
        await _seedDefaultWarehouse();
      }
      if (from < 4) {
        await m.database.customStatement(
          'CREATE INDEX IF NOT EXISTS idx_products_designation ON products (designation)',
        );
        await m.database.customStatement(
          'CREATE INDEX IF NOT EXISTS idx_products_brand ON products (brand)',
        );
        await m.database.customStatement(
          'CREATE INDEX IF NOT EXISTS idx_clients_name ON clients (name)',
        );
        await m.database.customStatement(
          'CREATE INDEX IF NOT EXISTS idx_sales_created_at ON sales (created_at)',
        );
      }
      if (from < 5) {
        await m.addColumn(products, products.barcode);
        await m.addColumn(products, products.qrCode);
        await m.database.customStatement(
          'CREATE INDEX IF NOT EXISTS idx_products_barcode ON products (barcode)',
        );
        await m.database.customStatement(
          'CREATE INDEX IF NOT EXISTS idx_products_qr_code ON products (qr_code)',
        );
      }
      if (from < 6) {
        await m.createTable(businessProfiles);
      }
      if (from < 7) {
        await m.createTable(securityQuestions);
      }
      if (from < 8) {
        await m.createTable(auditLog);
        await m.createTable(settings);
      }
      if (from < 9) {
        await m.addColumn(users, users.isActive);
      }
      if (from < 10) {
        await m.addColumn(products, products.isPublic);
      }
      if (from < 11) {
        await m.createTable(salePayments);
      }
      if (from < 12) {
        await m.createTable(returnCases);
        await m.createTable(returnItems);
      }
    },
  );

  Future<void> _seedDefaultWarehouse() async {
    final existing = await select(warehouses).get();
    if (existing.isEmpty) {
      await into(warehouses).insert(
        WarehousesCompanion.insert(
          name: 'Principal',
          address: const Value(null),
          isDefault: const Value(1),
        ),
      );
    }
  }

  Future<void> _seedCategories() async {
    const categoryNames = [
      'Téléphones portables',
      'Ordinateurs',
      'Écrans et Télévisions',
      'Accessoires Téléphones',
      'Accessoires Ordinateurs',
      'Accessoires Divers',
    ];
    for (final name in categoryNames) {
      await into(categories).insert(CategoriesCompanion.insert(name: name));
    }
  }
}
