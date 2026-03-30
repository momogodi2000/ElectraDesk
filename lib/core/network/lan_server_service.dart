import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_router/shelf_router.dart';

import 'package:electradesk/core/database/app_database.dart';

class LanServerService {
  LanServerService(this._db);

  final AppDatabase _db;
  HttpServer? _server;
  String _sharedToken = '';

  bool get isRunning => _server != null;
  int? get port => _server?.port;
  String? get host => _server?.address.address;

  Future<void> start({
    required String bindHost,
    required int bindPort,
    required String sharedToken,
  }) async {
    if (_server != null) return;
    _sharedToken = sharedToken;

    final router = Router()
      ..get('/api/v1/health', _healthHandler)
      ..post('/api/v1/auth/validate', _validateHandler)
      ..get('/api/v1/settings/<key>', _getSettingHandler)
      ..get('/api/v1/clients', _listClients)
      ..get('/api/v1/categories', _listCategories)
      ..post('/api/v1/clients', _createClient)
      ..put('/api/v1/clients/<id>', _updateClient)
      ..delete('/api/v1/clients/<id>', _deleteClient)
      ..get('/api/v1/suppliers', _listSuppliers)
      ..post('/api/v1/suppliers', _createSupplier)
      ..put('/api/v1/suppliers/<id>', _updateSupplier)
      ..delete('/api/v1/suppliers/<id>', _deleteSupplier)
      ..get('/api/v1/products', _listProducts)
      ..post('/api/v1/products', _createProduct)
      ..put('/api/v1/products/<id>', _updateProduct)
      ..delete('/api/v1/products/<id>', _deleteProduct)
      ..get('/api/v1/expenses', _listExpenses)
      ..post('/api/v1/expenses', _createExpense)
      ..put('/api/v1/expenses/<id>', _updateExpense)
      ..delete('/api/v1/expenses/<id>', _deleteExpense)
      ..get('/api/v1/promotions', _listPromotions)
      ..post('/api/v1/promotions', _createPromotion)
      ..put('/api/v1/promotions/<id>', _updatePromotion)
      ..delete('/api/v1/promotions/<id>', _deletePromotion)
      ..get('/api/v1/warehouses', _listWarehouses)
      ..post('/api/v1/warehouses', _createWarehouse)
      ..put('/api/v1/warehouses/<id>', _updateWarehouse)
      ..delete('/api/v1/warehouses/<id>', _deleteWarehouse)
      ..get('/api/v1/purchase-orders', _listPurchaseOrders)
      ..post('/api/v1/purchase-orders', _createPurchaseOrder)
      ..put('/api/v1/purchase-orders/<id>', _updatePurchaseOrder)
      ..delete('/api/v1/purchase-orders/<id>', _deletePurchaseOrder)
      ..get('/api/v1/purchase-orders/<id>/items', _listPurchaseOrderItems)
      ..post('/api/v1/purchase-orders/<id>/items', _createPurchaseOrderItem)
      ..put('/api/v1/purchase-order-items/<id>', _updatePurchaseOrderItem)
      ..get('/api/v1/stock/products', _stockProducts)
      ..get('/api/v1/stock/movements', _stockMovements)
      ..post('/api/v1/stock/add-entry', _stockAddEntry)
      ..post('/api/v1/stock/inventory', _stockInventory);

    final handler =
        const Pipeline().addMiddleware(logRequests()).addHandler(router.call);
    _server = await shelf_io.serve(handler, bindHost, bindPort);
  }

  Future<void> stop() async {
    final server = _server;
    _server = null;
    if (server != null) {
      await server.close(force: true);
    }
  }

  Response _healthHandler(Request request) {
    return _json({
      'status': 'ok',
      'service': 'electradesk-master',
      'timestamp': DateTime.now().toUtc().toIso8601String(),
      'server_host': host,
      'server_port': port,
    });
  }

  Response _validateHandler(Request request) {
    final authError = _ensureToken(request);
    if (authError != null) return authError;
    return _json({'ok': true, 'timestamp': DateTime.now().toUtc().toIso8601String()});
  }

  Future<Response> _getSettingHandler(Request request, String key) async {
    final authError = _ensureToken(request);
    if (authError != null) return authError;
    final row = await (_db.select(_db.settings)..where((s) => s.key.equals(key)))
        .getSingleOrNull();
    if (row == null) return _error('not_found', 'Setting key not found', 404);
    return _json({'key': row.key, 'value': row.value});
  }

  Future<Response> _listClients(Request request) async {
    final authError = _ensureToken(request);
    if (authError != null) return authError;
    final rows = await _db.select(_db.clients).get();
    return _json({'items': rows.map((e) => e.toJson()).toList()});
  }

  Future<Response> _listCategories(Request request) async {
    final authError = _ensureToken(request);
    if (authError != null) return authError;
    final rows = await _db.select(_db.categories).get();
    return _json({'items': rows.map((e) => e.toJson()).toList()});
  }

  Future<Response> _createClient(Request request) async {
    final guard = _ensureAdminWrite(request);
    if (guard != null) return guard;
    final body = await _body(request);
    final id = await _db.into(_db.clients).insert(
          ClientsCompanion.insert(
            name: body['name']?.toString() ?? '',
            phone: Value(body['phone']?.toString()),
            email: Value(body['email']?.toString()),
            address: Value(body['address']?.toString()),
            nifCni: Value(body['nifCni']?.toString()),
            loyaltyPoints: Value((body['loyaltyPoints'] as num?)?.toInt() ?? 0),
            createdAt: _readDate(body['createdAt']) ?? DateTime.now(),
            updatedAt: _readDate(body['updatedAt']) ?? DateTime.now(),
          ),
        );
    return _json({'id': id}, statusCode: 201);
  }

  Future<Response> _updateClient(Request request, String id) async {
    final guard = _ensureAdminWrite(request);
    if (guard != null) return guard;
    final body = await _body(request);
    final ok = await _db.update(_db.clients).replace(
          Client(
            id: int.parse(id),
            name: body['name']?.toString() ?? '',
            phone: body['phone']?.toString(),
            email: body['email']?.toString(),
            address: body['address']?.toString(),
            nifCni: body['nifCni']?.toString(),
            loyaltyPoints: (body['loyaltyPoints'] as num?)?.toInt() ?? 0,
            createdAt: _readDate(body['createdAt']) ?? DateTime.now(),
            updatedAt: _readDate(body['updatedAt']) ?? DateTime.now(),
          ),
        );
    return _json({'updated': ok});
  }

  Future<Response> _deleteClient(Request request, String id) async {
    final guard = _ensureAdminWrite(request);
    if (guard != null) return guard;
    final count = await (_db.delete(_db.clients)..where((c) => c.id.equals(int.parse(id)))).go();
    return _json({'deleted': count});
  }

  Future<Response> _listSuppliers(Request request) async {
    final authError = _ensureToken(request);
    if (authError != null) return authError;
    final rows = await _db.select(_db.suppliers).get();
    return _json({'items': rows.map((e) => e.toJson()).toList()});
  }

  Future<Response> _createSupplier(Request request) async {
    final guard = _ensureAdminWrite(request);
    if (guard != null) return guard;
    final body = await _body(request);
    final id = await _db.into(_db.suppliers).insert(
          SuppliersCompanion.insert(
            name: body['name']?.toString() ?? '',
            phone: Value(body['phone']?.toString()),
            email: Value(body['email']?.toString()),
            address: Value(body['address']?.toString()),
            paymentTerms: Value(body['paymentTerms']?.toString()),
            createdAt: _readDate(body['createdAt']) ?? DateTime.now(),
            updatedAt: _readDate(body['updatedAt']) ?? DateTime.now(),
          ),
        );
    return _json({'id': id}, statusCode: 201);
  }

  Future<Response> _updateSupplier(Request request, String id) async {
    final guard = _ensureAdminWrite(request);
    if (guard != null) return guard;
    final body = await _body(request);
    final ok = await _db.update(_db.suppliers).replace(
          Supplier(
            id: int.parse(id),
            name: body['name']?.toString() ?? '',
            phone: body['phone']?.toString(),
            email: body['email']?.toString(),
            address: body['address']?.toString(),
            paymentTerms: body['paymentTerms']?.toString(),
            createdAt: _readDate(body['createdAt']) ?? DateTime.now(),
            updatedAt: _readDate(body['updatedAt']) ?? DateTime.now(),
          ),
        );
    return _json({'updated': ok});
  }

  Future<Response> _deleteSupplier(Request request, String id) async {
    final guard = _ensureAdminWrite(request);
    if (guard != null) return guard;
    final count = await (_db.delete(_db.suppliers)..where((c) => c.id.equals(int.parse(id)))).go();
    return _json({'deleted': count});
  }

  Future<Response> _listProducts(Request request) async {
    final authError = _ensureToken(request);
    if (authError != null) return authError;
    final rows = await _db.select(_db.products).get();
    return _json({'items': rows.map((e) => e.toJson()).toList()});
  }

  Future<Response> _createProduct(Request request) async {
    final guard = _ensureAdminWrite(request);
    if (guard != null) return guard;
    final body = await _body(request);
    final id = await _db.into(_db.products).insert(
          ProductsCompanion.insert(
            ref: body['ref']?.toString() ?? '',
            designation: body['designation']?.toString() ?? '',
            brand: body['brand']?.toString() ?? '',
            model: body['model']?.toString() ?? '',
            purchasePriceHt: (body['purchasePriceHt'] as num?)?.toDouble() ?? 0,
            salePriceTtc: (body['salePriceTtc'] as num?)?.toDouble() ?? 0,
            marginPct: (body['marginPct'] as num?)?.toDouble() ?? 0,
            qtyStock: (body['qtyStock'] as num?)?.toInt() ?? 0,
            thresholdAlert: (body['thresholdAlert'] as num?)?.toInt() ?? 0,
            entryDate: _readDate(body['entryDate']) ?? DateTime.now(),
            status: body['status']?.toString() ?? 'actif',
            createdAt: _readDate(body['createdAt']) ?? DateTime.now(),
            updatedAt: _readDate(body['updatedAt']) ?? DateTime.now(),
            barcode: Value(body['barcode']?.toString()),
            qrCode: Value(body['qrCode']?.toString()),
            categoryId: Value((body['categoryId'] as num?)?.toInt()),
            color: Value(body['color']?.toString()),
            specs: Value(body['specs']?.toString()),
            supplierIds: Value(body['supplierIds']?.toString()),
          ),
        );
    return _json({'id': id}, statusCode: 201);
  }

  Future<Response> _updateProduct(Request request, String id) async {
    final guard = _ensureAdminWrite(request);
    if (guard != null) return guard;
    final body = await _body(request);
    final ok = await _db.update(_db.products).replace(
          Product(
            id: int.parse(id),
            ref: body['ref']?.toString() ?? '',
            barcode: body['barcode']?.toString(),
            qrCode: body['qrCode']?.toString(),
            categoryId: (body['categoryId'] as num?)?.toInt(),
            designation: body['designation']?.toString() ?? '',
            brand: body['brand']?.toString() ?? '',
            model: body['model']?.toString() ?? '',
            color: body['color']?.toString(),
            specs: body['specs']?.toString(),
            purchasePriceHt: (body['purchasePriceHt'] as num?)?.toDouble() ?? 0,
            salePriceTtc: (body['salePriceTtc'] as num?)?.toDouble() ?? 0,
            marginPct: (body['marginPct'] as num?)?.toDouble() ?? 0,
            qtyStock: (body['qtyStock'] as num?)?.toInt() ?? 0,
            thresholdAlert: (body['thresholdAlert'] as num?)?.toInt() ?? 0,
            supplierIds: body['supplierIds']?.toString(),
            entryDate: _readDate(body['entryDate']) ?? DateTime.now(),
            status: body['status']?.toString() ?? 'actif',
            createdAt: _readDate(body['createdAt']) ?? DateTime.now(),
            updatedAt: _readDate(body['updatedAt']) ?? DateTime.now(),
          ),
        );
    return _json({'updated': ok});
  }

  Future<Response> _deleteProduct(Request request, String id) async {
    final guard = _ensureAdminWrite(request);
    if (guard != null) return guard;
    final count = await (_db.delete(_db.products)..where((c) => c.id.equals(int.parse(id)))).go();
    return _json({'deleted': count});
  }

  Future<Response> _listExpenses(Request request) async {
    final authError = _ensureToken(request);
    if (authError != null) return authError;
    final rows = await _db.select(_db.expenses).get();
    return _json({'items': rows.map((e) => e.toJson()).toList()});
  }

  Future<Response> _createExpense(Request request) async {
    final guard = _ensureAdminWrite(request);
    if (guard != null) return guard;
    final body = await _body(request);
    final id = await _db.into(_db.expenses).insert(
          ExpensesCompanion.insert(
            category: body['category']?.toString() ?? '',
            amount: (body['amount'] as num?)?.toDouble() ?? 0,
            date: _readDate(body['date']) ?? DateTime.now(),
            userId: (body['userId'] as num?)?.toInt() ?? 1,
            createdAt: _readDate(body['createdAt']) ?? DateTime.now(),
            reason: Value(body['reason']?.toString()),
          ),
        );
    return _json({'id': id}, statusCode: 201);
  }

  Future<Response> _updateExpense(Request request, String id) async {
    final guard = _ensureAdminWrite(request);
    if (guard != null) return guard;
    final body = await _body(request);
    final ok = await _db.update(_db.expenses).replace(
          Expense(
            id: int.parse(id),
            category: body['category']?.toString() ?? '',
            amount: (body['amount'] as num?)?.toDouble() ?? 0,
            date: _readDate(body['date']) ?? DateTime.now(),
            reason: body['reason']?.toString(),
            userId: (body['userId'] as num?)?.toInt() ?? 1,
            createdAt: _readDate(body['createdAt']) ?? DateTime.now(),
          ),
        );
    return _json({'updated': ok});
  }

  Future<Response> _deleteExpense(Request request, String id) async {
    final guard = _ensureAdminWrite(request);
    if (guard != null) return guard;
    final count = await (_db.delete(_db.expenses)..where((c) => c.id.equals(int.parse(id)))).go();
    return _json({'deleted': count});
  }

  Future<Response> _listPromotions(Request request) async {
    final authError = _ensureToken(request);
    if (authError != null) return authError;
    final rows = await _db.select(_db.promotions).get();
    return _json({'items': rows.map((e) => e.toJson()).toList()});
  }

  Future<Response> _createPromotion(Request request) async {
    final guard = _ensureAdminWrite(request);
    if (guard != null) return guard;
    final body = await _body(request);
    final id = await _db.into(_db.promotions).insert(
          PromotionsCompanion.insert(
            code: body['code']?.toString() ?? '',
            type: body['type']?.toString() ?? 'pct',
            value: (body['value'] as num?)?.toDouble() ?? 0,
            startDate: _readDate(body['startDate']) ?? DateTime.now(),
            endDate:
                _readDate(body['endDate']) ?? DateTime.now().add(const Duration(days: 1)),
            createdAt: _readDate(body['createdAt']) ?? DateTime.now(),
            active: Value((body['active'] as num?)?.toInt() ?? 1),
          ),
        );
    return _json({'id': id}, statusCode: 201);
  }

  Future<Response> _updatePromotion(Request request, String id) async {
    final guard = _ensureAdminWrite(request);
    if (guard != null) return guard;
    final body = await _body(request);
    final ok = await _db.update(_db.promotions).replace(
          Promotion(
            id: int.parse(id),
            code: body['code']?.toString() ?? '',
            type: body['type']?.toString() ?? 'pct',
            value: (body['value'] as num?)?.toDouble() ?? 0,
            startDate: _readDate(body['startDate']) ?? DateTime.now(),
            endDate:
                _readDate(body['endDate']) ?? DateTime.now().add(const Duration(days: 1)),
            active: (body['active'] as num?)?.toInt() ?? 1,
            createdAt: _readDate(body['createdAt']) ?? DateTime.now(),
          ),
        );
    return _json({'updated': ok});
  }

  Future<Response> _deletePromotion(Request request, String id) async {
    final guard = _ensureAdminWrite(request);
    if (guard != null) return guard;
    final count =
        await (_db.delete(_db.promotions)..where((c) => c.id.equals(int.parse(id)))).go();
    return _json({'deleted': count});
  }

  Future<Response> _listWarehouses(Request request) async {
    final authError = _ensureToken(request);
    if (authError != null) return authError;
    final rows = await _db.select(_db.warehouses).get();
    return _json({'items': rows.map((e) => e.toJson()).toList()});
  }

  Future<Response> _createWarehouse(Request request) async {
    final guard = _ensureAdminWrite(request);
    if (guard != null) return guard;
    final body = await _body(request);
    final id = await _db.into(_db.warehouses).insert(
          WarehousesCompanion.insert(
            name: body['name']?.toString() ?? '',
            address: Value(body['address']?.toString()),
            isDefault: Value((body['isDefault'] as num?)?.toInt() ?? 0),
          ),
        );
    return _json({'id': id}, statusCode: 201);
  }

  Future<Response> _updateWarehouse(Request request, String id) async {
    final guard = _ensureAdminWrite(request);
    if (guard != null) return guard;
    final body = await _body(request);
    final ok = await _db.update(_db.warehouses).replace(
          Warehouse(
            id: int.parse(id),
            name: body['name']?.toString() ?? '',
            address: body['address']?.toString(),
            isDefault: (body['isDefault'] as num?)?.toInt() ?? 0,
          ),
        );
    return _json({'updated': ok});
  }

  Future<Response> _deleteWarehouse(Request request, String id) async {
    final guard = _ensureAdminWrite(request);
    if (guard != null) return guard;
    final count =
        await (_db.delete(_db.warehouses)..where((c) => c.id.equals(int.parse(id)))).go();
    return _json({'deleted': count});
  }

  Future<Response> _listPurchaseOrders(Request request) async {
    final authError = _ensureToken(request);
    if (authError != null) return authError;
    final rows = await _db.select(_db.purchaseOrders).get();
    return _json({'items': rows.map((e) => e.toJson()).toList()});
  }

  Future<Response> _createPurchaseOrder(Request request) async {
    final guard = _ensureAdminWrite(request);
    if (guard != null) return guard;
    final body = await _body(request);
    final id = await _db.into(_db.purchaseOrders).insert(
          PurchaseOrdersCompanion.insert(
            supplierId: (body['supplierId'] as num?)?.toInt() ?? 0,
            status: body['status']?.toString() ?? 'draft',
            createdAt: _readDate(body['createdAt']) ?? DateTime.now(),
            userId: (body['userId'] as num?)?.toInt() ?? 1,
            receivedAt: Value(_readDate(body['receivedAt'])),
          ),
        );
    return _json({'id': id}, statusCode: 201);
  }

  Future<Response> _updatePurchaseOrder(Request request, String id) async {
    final guard = _ensureAdminWrite(request);
    if (guard != null) return guard;
    final body = await _body(request);
    final ok = await _db.update(_db.purchaseOrders).replace(
          PurchaseOrder(
            id: int.parse(id),
            supplierId: (body['supplierId'] as num?)?.toInt() ?? 0,
            status: body['status']?.toString() ?? 'draft',
            createdAt: _readDate(body['createdAt']) ?? DateTime.now(),
            receivedAt: _readDate(body['receivedAt']),
            userId: (body['userId'] as num?)?.toInt() ?? 1,
          ),
        );
    return _json({'updated': ok});
  }

  Future<Response> _deletePurchaseOrder(Request request, String id) async {
    final guard = _ensureAdminWrite(request);
    if (guard != null) return guard;
    final orderId = int.parse(id);
    await (_db.delete(_db.purchaseOrderItems)..where((i) => i.orderId.equals(orderId))).go();
    final count =
        await (_db.delete(_db.purchaseOrders)..where((o) => o.id.equals(orderId))).go();
    return _json({'deleted': count});
  }

  Future<Response> _listPurchaseOrderItems(Request request, String id) async {
    final authError = _ensureToken(request);
    if (authError != null) return authError;
    final rows = await (_db.select(_db.purchaseOrderItems)
          ..where((i) => i.orderId.equals(int.parse(id))))
        .get();
    return _json({'items': rows.map((e) => e.toJson()).toList()});
  }

  Future<Response> _createPurchaseOrderItem(Request request, String id) async {
    final guard = _ensureAdminWrite(request);
    if (guard != null) return guard;
    final body = await _body(request);
    final itemId = await _db.into(_db.purchaseOrderItems).insert(
          PurchaseOrderItemsCompanion.insert(
            orderId: int.parse(id),
            productId: (body['productId'] as num?)?.toInt() ?? 0,
            qtyOrdered: (body['qtyOrdered'] as num?)?.toInt() ?? 0,
            unitPriceHt: (body['unitPriceHt'] as num?)?.toDouble() ?? 0,
            qtyReceived: Value((body['qtyReceived'] as num?)?.toInt() ?? 0),
          ),
        );
    return _json({'id': itemId}, statusCode: 201);
  }

  Future<Response> _updatePurchaseOrderItem(Request request, String id) async {
    final guard = _ensureAdminWrite(request);
    if (guard != null) return guard;
    final body = await _body(request);
    final ok = await _db.update(_db.purchaseOrderItems).replace(
          PurchaseOrderItem(
            id: int.parse(id),
            orderId: (body['orderId'] as num?)?.toInt() ?? 0,
            productId: (body['productId'] as num?)?.toInt() ?? 0,
            qtyOrdered: (body['qtyOrdered'] as num?)?.toInt() ?? 0,
            qtyReceived: (body['qtyReceived'] as num?)?.toInt() ?? 0,
            unitPriceHt: (body['unitPriceHt'] as num?)?.toDouble() ?? 0,
          ),
        );
    return _json({'updated': ok});
  }

  Future<Response> _stockProducts(Request request) async {
    final authError = _ensureToken(request);
    if (authError != null) return authError;
    final rows = await _db.select(_db.products).get();
    return _json({'items': rows.map((e) => e.toJson()).toList()});
  }

  Future<Response> _stockMovements(Request request) async {
    final authError = _ensureToken(request);
    if (authError != null) return authError;
    final limit = int.tryParse(request.url.queryParameters['limit'] ?? '500') ?? 500;
    final productId = int.tryParse(request.url.queryParameters['productId'] ?? '');
    var q = _db.select(_db.stockMovements)
      ..orderBy([(t) => OrderingTerm.desc(t.createdAt)])
      ..limit(limit);
    if (productId != null) {
      q = q..where((m) => m.productId.equals(productId));
    }
    final rows = await q.get();
    return _json({'items': rows.map((e) => e.toJson()).toList()});
  }

  Future<Response> _stockAddEntry(Request request) async {
    final guard = _ensureAdminWrite(request);
    if (guard != null) return guard;
    final body = await _body(request);
    final productId = (body['productId'] as num).toInt();
    final qty = (body['qty'] as num).toInt();
    final reason = body['reason']?.toString() ?? '';
    final userId = (body['userId'] as num?)?.toInt() ?? 1;
    final product = await (_db.select(_db.products)..where((p) => p.id.equals(productId))).getSingle();
    final newQty = product.qtyStock + qty;
    await (_db.update(_db.products)..where((p) => p.id.equals(productId)))
        .write(ProductsCompanion(qtyStock: Value(newQty)));
    await _db.into(_db.stockMovements).insert(
          StockMovementsCompanion.insert(
            productId: productId,
            type: 'entree',
            qty: qty,
            reason: Value(reason),
            userId: userId,
            createdAt: DateTime.now(),
          ),
        );
    return _json({'ok': true});
  }

  Future<Response> _stockInventory(Request request) async {
    final guard = _ensureAdminWrite(request);
    if (guard != null) return guard;
    final body = await _body(request);
    final productId = (body['productId'] as num).toInt();
    final countedQty = (body['countedQty'] as num).toInt();
    final userId = (body['userId'] as num?)?.toInt() ?? 1;
    final product = await (_db.select(_db.products)..where((p) => p.id.equals(productId))).getSingle();
    final diff = countedQty - product.qtyStock;
    await _db.into(_db.inventoryCounts).insert(
          InventoryCountsCompanion.insert(
            productId: productId,
            countedQty: countedQty,
            systemQty: product.qtyStock,
            diff: diff,
            date: DateTime.now(),
            userId: userId,
          ),
        );
    if (diff != 0) {
      await (_db.update(_db.products)..where((p) => p.id.equals(productId)))
          .write(ProductsCompanion(qtyStock: Value(countedQty)));
      await _db.into(_db.stockMovements).insert(
            StockMovementsCompanion.insert(
              productId: productId,
              type: diff > 0 ? 'entree' : 'sortie',
              qty: diff.abs(),
              reason: const Value('Inventaire'),
              userId: userId,
              createdAt: DateTime.now(),
            ),
          );
    }
    return _json({'ok': true});
  }

  Response? _ensureToken(Request request) {
    final incoming = request.headers['x-electradesk-token'] ?? '';
    if (_sharedToken.isEmpty || incoming != _sharedToken) {
      return _error('unauthorized', 'Missing or invalid token', 401);
    }
    return null;
  }

  Response? _ensureAdminWrite(Request request) {
    final tokenError = _ensureToken(request);
    if (tokenError != null) return tokenError;
    final role = (request.headers['x-electradesk-role'] ?? 'ADMIN').toUpperCase();
    if (role != 'ADMIN') {
      return _error('forbidden', 'Insufficient privileges', 403);
    }
    return null;
  }

  DateTime? _readDate(Object? value) {
    if (value == null) return null;
    if (value is String && value.isNotEmpty) return DateTime.tryParse(value);
    return null;
  }

  Future<Map<String, dynamic>> _body(Request request) async {
    final raw = await request.readAsString();
    if (raw.trim().isEmpty) return <String, dynamic>{};
    final decoded = jsonDecode(raw);
    if (decoded is Map<String, dynamic>) return decoded;
    return <String, dynamic>{};
  }

  Response _error(String code, String message, int statusCode) {
    return _json(
      {
        'error': code,
        'message': message,
        'timestamp': DateTime.now().toUtc().toIso8601String(),
      },
      statusCode: statusCode,
    );
  }

  Response _json(Map<String, Object?> payload, {int statusCode = 200}) {
    return Response(
      statusCode,
      body: jsonEncode(payload),
      headers: {'content-type': 'application/json'},
    );
  }
}
