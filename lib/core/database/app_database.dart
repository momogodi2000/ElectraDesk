import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';

part 'app_database.g.dart';

class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  IntColumn get parentId => integer().nullable().references(Categories, #id)();
}

class Products extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get ref => text().unique()();
  IntColumn get categoryId => integer().nullable().references(Categories, #id)();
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

class DailyReportLog extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get reportDate => dateTime()();
  TextColumn get pdfPath => text().nullable()();
  DateTimeColumn get emailSentAt => dateTime().nullable()();
  DateTimeColumn get driveSyncedAt => dateTime().nullable()();
  TextColumn get status => text()();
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
    CreditSales,
    CashSessions,
    CashMovements,
    AuditLog,
    Settings,
    DailyReportLog,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase({required String path})
      : super(NativeDatabase.createInBackground(File(path)));

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
          await _seedCategories();
        },
        onUpgrade: (Migrator m, int from, int to) async {
          if (from < 2) {
            await m.addColumn(products, products.categoryId);
          }
        },
      );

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
