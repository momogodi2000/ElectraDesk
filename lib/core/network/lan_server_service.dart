import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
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
      ..post('/api/v1/auth/login', _loginHandler)
      ..get('/api/v1/auth/user/<id>', _getUserByIdHandler)
      ..get('/api/v1/auth/security-questions', _getSecurityQuestionsHandler)
      ..post('/api/v1/auth/reset-with-questions', _resetWithQuestionsHandler)
      ..post('/api/v1/auth/reset-with-code', _resetWithCodeHandler)
      ..get('/api/v1/settings/<key>', _getSettingHandler)
      ..get('/api/v1/users', _listUsers)
      ..post('/api/v1/users', _createUser)
      ..put('/api/v1/users/<id>', _updateUser)
      ..delete('/api/v1/users/<id>', _deleteUser)
      ..get('/api/v1/returns', _listReturns)
      ..post('/api/v1/returns', _createReturn)
      ..put('/api/v1/returns/<id>', _updateReturn)
      ..get('/api/v1/sales/by-invoice/<invoice>', _saleByInvoice)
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
      ..get('/api/v1/sales', _listSales)
      ..get('/api/v1/stock/products', _stockProducts)
      ..get('/api/v1/stock/movements', _stockMovements)
      ..post('/api/v1/stock/add-entry', _stockAddEntry)
      ..post('/api/v1/stock/inventory', _stockInventory)
      ..get('/api/v1/dashboard/today-sales', _todaySales)
      ..get('/api/v1/dashboard/today-sales-count', _todaySalesCount)
      ..get('/api/v1/dashboard/low-stock-count', _lowStockCount)
      ..get('/api/v1/dashboard/open-cash-balance', _openCashBalance)
      ..get('/api/v1/dashboard/has-open-cash-session', _hasOpenCashSession);

    final handler = const Pipeline()
        .addMiddleware(logRequests())
        .addHandler(router.call);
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
    return _json({
      'ok': true,
      'timestamp': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<Response> _loginHandler(Request request) async {
    final authError = _ensureToken(request);
    if (authError != null) return authError;
    final body = await _body(request);
    final login = body['login']?.toString() ?? '';
    final passwordHash = body['password_hash']?.toString() ?? '';
    if (login.isEmpty || passwordHash.isEmpty) {
      return _error(
        'validation_error',
        'login and password_hash are required',
        400,
      );
    }

    final users = await (_db.select(
      _db.users,
    )..where((u) => u.login.equals(login))).get();
    User? user;
    for (final candidate in users) {
      if (candidate.passwordHash == passwordHash) {
        user = candidate;
        break;
      }
    }
    if (user == null) {
      return _error('unauthorized', 'Invalid credentials', 401);
    }

    final userId = user.id;
    await (_db.update(_db.users)..where((u) => u.id.equals(userId))).write(
      UsersCompanion(lastLogin: Value(DateTime.now())),
    );
    final refreshedUser = await (_db.select(
      _db.users,
    )..where((u) => u.id.equals(userId))).getSingle();
    return _json({'user': _sanitizeUser(refreshedUser)});
  }

  Future<Response> _getUserByIdHandler(Request request, String id) async {
    final authError = _ensureToken(request);
    if (authError != null) return authError;
    final user = await (_db.select(
      _db.users,
    )..where((u) => u.id.equals(int.parse(id)))).getSingleOrNull();
    if (user == null) return _error('not_found', 'User not found', 404);
    return _json({'user': _sanitizeUser(user)});
  }

  Future<Response> _listUsers(Request request) async {
    final authError = _ensureAdminWrite(request);
    if (authError != null) return authError;

    final rows = await (_db.select(_db.users).join([
          innerJoin(
            _db.employees,
            _db.employees.id.equalsExp(_db.users.employeeId),
          ),
        ])
          ..orderBy([OrderingTerm.asc(_db.users.id)]))
        .get();

    return _json({
      'items': rows.map((r) {
        final u = r.readTable(_db.users);
        final e = r.readTable(_db.employees);
        return {
          'id': u.id,
          'login': u.login,
          'role': u.role,
          'isActive': u.isActive,
          'lastLogin': u.lastLogin?.toIso8601String(),
          'employeeName': e.name,
          'employeePosition': e.position,
        };
      }).toList(),
    });
  }

  Future<Response> _createUser(Request request) async {
    final authError = _ensureAdminWrite(request);
    if (authError != null) return authError;
    final body = await _body(request);

    final name = body['name']?.toString().trim() ?? '';
    final position = body['position']?.toString().trim() ?? '';
    final phone = body['phone']?.toString().trim();
    final email = body['email']?.toString().trim();
    final login = body['login']?.toString().trim() ?? '';
    final passwordHash = body['password_hash']?.toString() ?? '';
    final role = body['role']?.toString().trim().toUpperCase() ?? '';

    if (name.isEmpty ||
        position.isEmpty ||
        login.isEmpty ||
        passwordHash.isEmpty ||
        role.isEmpty) {
      return _error(
        'validation_error',
        'name, position, login, password_hash and role are required',
        400,
      );
    }

    final now = DateTime.now();
    try {
      final employeeId = await _db.into(_db.employees).insert(
            EmployeesCompanion.insert(
              name: name,
              phone: phone == null || phone.isEmpty ? const Value.absent() : Value(phone),
              email: email == null || email.isEmpty ? const Value.absent() : Value(email),
              position: position,
              hireDate: now,
              createdAt: now,
              updatedAt: now,
            ),
          );

      final userId = await _db.into(_db.users).insert(
            UsersCompanion.insert(
              employeeId: employeeId,
              login: login,
              passwordHash: passwordHash,
              role: role,
              createdAt: now,
              updatedAt: now,
            ),
          );
      return _json({'id': userId}, statusCode: 201);
    } catch (e) {
      return _error('conflict', '$e', 409);
    }
  }

  Future<Response> _updateUser(Request request, String id) async {
    final authError = _ensureAdminWrite(request);
    if (authError != null) return authError;
    final body = await _body(request);
    final userId = int.tryParse(id);
    if (userId == null) return _error('validation_error', 'Invalid user id', 400);

    final newRole = body['role']?.toString().trim();
    final isActiveRaw = body['is_active'];
    final passwordHash = body['password_hash']?.toString();

    final user = await (_db.select(_db.users)..where((u) => u.id.equals(userId)))
        .getSingleOrNull();
    if (user == null) return _error('not_found', 'User not found', 404);

    final requesterRole =
        (request.headers['x-electradesk-role'] ?? 'ADMIN').toUpperCase();
    if (user.role.toUpperCase() == 'MASTER' && requesterRole != 'MASTER') {
      return _error('forbidden', 'Cannot modify MASTER user', 403);
    }

    final companion = UsersCompanion(
      role: newRole == null || newRole.trim().isEmpty
          ? const Value.absent()
          : Value(newRole.trim().toUpperCase()),
      isActive: isActiveRaw == null
          ? const Value.absent()
          : Value((isActiveRaw is num ? isActiveRaw.toInt() : int.tryParse(isActiveRaw.toString()) ?? 1)),
      passwordHash: passwordHash == null || passwordHash.isEmpty
          ? const Value.absent()
          : Value(passwordHash),
      updatedAt: Value(DateTime.now()),
    );

    await (_db.update(_db.users)..where((u) => u.id.equals(userId))).write(companion);
    final refreshed =
        await (_db.select(_db.users)..where((u) => u.id.equals(userId))).getSingle();
    return _json({'user': _sanitizeUser(refreshed)});
  }

  Future<Response> _deleteUser(Request request, String id) async {
    final authError = _ensureAdminWrite(request);
    if (authError != null) return authError;
    final userId = int.tryParse(id);
    if (userId == null) return _error('validation_error', 'Invalid user id', 400);

    final user = await (_db.select(_db.users)..where((u) => u.id.equals(userId)))
        .getSingleOrNull();
    if (user == null) return _error('not_found', 'User not found', 404);

    final requesterRole =
        (request.headers['x-electradesk-role'] ?? 'ADMIN').toUpperCase();
    if (user.role.toUpperCase() == 'MASTER' && requesterRole != 'MASTER') {
      return _error('forbidden', 'Cannot delete MASTER user', 403);
    }

    if (user.role.toUpperCase() == 'MASTER') {
      final masters = await (_db.select(_db.users)
            ..where((u) => u.role.equals('MASTER')))
          .get();
      if (masters.length <= 1) {
        return _error('forbidden', 'Cannot delete last MASTER user', 403);
      }
    }

    await (_db.delete(_db.users)..where((u) => u.id.equals(userId))).go();
    await (_db.delete(_db.employees)..where((e) => e.id.equals(user.employeeId)))
        .go();
    return _json({'ok': true});
  }

  Future<Response> _listReturns(Request request) async {
    final authError = _ensureAdminWrite(request);
    if (authError != null) return authError;
    final rows = await (_db.select(_db.returnCases)
          ..orderBy([(r) => OrderingTerm.desc(r.createdAt)]))
        .get();
    return _json({
      'items': rows
          .map(
            (r) => {
              'id': r.id,
              'status': r.status,
              'invoiceNumber': r.invoiceNumber,
              'refundAmount': r.refundAmount,
              'createdAt': r.createdAt.toIso8601String(),
            },
          )
          .toList(),
    });
  }

  Future<Response> _createReturn(Request request) async {
    final authError = _ensureAdminWrite(request);
    if (authError != null) return authError;
    final body = await _body(request);
    final invoiceNumber = body['invoiceNumber']?.toString().trim() ?? '';
    final reason = body['reason']?.toString().trim() ?? '';
    final userId = (body['userId'] as num?)?.toInt() ?? 1;
    final itemsRaw = body['items'];
    if (invoiceNumber.isEmpty || itemsRaw is! List || itemsRaw.isEmpty) {
      return _error('validation_error', 'invoiceNumber and items are required', 400);
    }

    final now = DateTime.now();
    final sale = await (_db.select(_db.sales)
          ..where((s) => s.invoiceNumber.equals(invoiceNumber)))
        .getSingleOrNull();

    double refundAmount = 0;
    final parsed = <({int productId, int qty, double unitPrice})>[];
    for (final row in itemsRaw.whereType<Map>()) {
      final map = row.map((k, v) => MapEntry(k.toString(), v));
      final productId = (map['productId'] as num?)?.toInt();
      final qty = (map['qty'] as num?)?.toInt();
      final unitPrice = (map['unitPrice'] as num?)?.toDouble();
      if (productId == null || qty == null || unitPrice == null) continue;
      if (qty <= 0 || unitPrice < 0) continue;
      parsed.add((productId: productId, qty: qty, unitPrice: unitPrice));
      refundAmount += unitPrice * qty;
    }
    if (parsed.isEmpty) {
      return _error('validation_error', 'invalid items', 400);
    }

    final returnId = await _db.transaction(() async {
      final rid = await _db.into(_db.returnCases).insert(
            ReturnCasesCompanion.insert(
              saleId: sale == null ? const Value.absent() : Value(sale.id),
              invoiceNumber: Value(invoiceNumber),
              status: 'requested',
              reason: reason.isEmpty ? const Value.absent() : Value(reason),
              refundAmount: Value(refundAmount),
              userId: userId,
              createdAt: now,
              updatedAt: now,
            ),
          );
      for (final it in parsed) {
        await _db.into(_db.returnItems).insert(
              ReturnItemsCompanion.insert(
                returnCaseId: rid,
                productId: it.productId,
                qty: it.qty,
                unitPrice: it.unitPrice,
                total: it.unitPrice * it.qty,
              ),
            );
      }
      return rid;
    });

    return _json({'id': returnId}, statusCode: 201);
  }

  Future<Response> _updateReturn(Request request, String id) async {
    final authError = _ensureAdminWrite(request);
    if (authError != null) return authError;
    final returnId = int.tryParse(id);
    if (returnId == null) return _error('validation_error', 'Invalid id', 400);
    final body = await _body(request);
    final status = body['status']?.toString().trim().toLowerCase() ?? '';
    if (status != 'approved' && status != 'rejected') {
      return _error('validation_error', 'status must be approved or rejected', 400);
    }

    final rc = await (_db.select(_db.returnCases)
          ..where((r) => r.id.equals(returnId)))
        .getSingleOrNull();
    if (rc == null) return _error('not_found', 'Return not found', 404);

    final now = DateTime.now();
    await _db.transaction(() async {
      await (_db.update(_db.returnCases)..where((r) => r.id.equals(returnId))).write(
        ReturnCasesCompanion(
          status: Value(status),
          reason: body['reason'] == null
              ? const Value.absent()
              : Value(body['reason']?.toString().trim() ?? ''),
          updatedAt: Value(now),
        ),
      );
      if (status != 'approved') return;

      final items = await (_db.select(_db.returnItems)
            ..where((i) => i.returnCaseId.equals(returnId)))
          .get();
      for (final it in items) {
        final product = await (_db.select(_db.products)
              ..where((p) => p.id.equals(it.productId)))
            .getSingleOrNull();
        if (product == null) continue;
        await (_db.update(_db.products)..where((p) => p.id.equals(it.productId))).write(
          ProductsCompanion(qtyStock: Value(product.qtyStock + it.qty)),
        );
        await _db.into(_db.stockMovements).insert(
              StockMovementsCompanion.insert(
                productId: it.productId,
                type: 'entree',
                qty: it.qty,
                reason: Value('Retour ${rc.invoiceNumber ?? ''}'.trim()),
                refDoc: Value(rc.invoiceNumber),
                userId: rc.userId,
                createdAt: now,
              ),
            );
      }
    });

    return _json({'ok': true});
  }

  Future<Response> _saleByInvoice(Request request, String invoice) async {
    final authError = _ensureToken(request);
    if (authError != null) return authError;
    final inv = invoice.trim();
    if (inv.isEmpty) return _error('validation_error', 'Invalid invoice', 400);

    final sale = await (_db.select(_db.sales)..where((s) => s.invoiceNumber.equals(inv)))
        .getSingleOrNull();
    if (sale == null) return _error('not_found', 'Sale not found', 404);

    final saleItems =
        await (_db.select(_db.saleItems)..where((i) => i.saleId.equals(sale.id))).get();
    final productIds = saleItems.map((e) => e.productId).toSet().toList();
    final products = productIds.isEmpty
        ? const <Product>[]
        : await (_db.select(_db.products)..where((p) => p.id.isIn(productIds))).get();
    final nameById = {for (final p in products) p.id: p.designation};

    final returnCases = await (_db.select(_db.returnCases)
          ..where((r) => r.saleId.equals(sale.id) & r.status.isNotIn(['rejected'])))
        .get();
    final returnCaseIds = returnCases.map((r) => r.id).toList();
    final returnedItems = returnCaseIds.isEmpty
        ? const <ReturnItem>[]
        : await (_db.select(_db.returnItems)..where((i) => i.returnCaseId.isIn(returnCaseIds)))
            .get();
    final returnedQtyByProduct = <int, int>{};
    for (final ri in returnedItems) {
      returnedQtyByProduct.update(ri.productId, (v) => v + ri.qty, ifAbsent: () => ri.qty);
    }

    return _json({
      'saleId': sale.id,
      'invoiceNumber': sale.invoiceNumber,
      'createdAt': sale.createdAt.toIso8601String(),
      'items': saleItems
          .map(
            (si) => {
              'productId': si.productId,
              'designation': nameById[si.productId] ?? 'Produit #${si.productId}',
              'qtySold': si.qty,
              'unitPrice': si.unitPrice,
              'qtyAlreadyReturned': returnedQtyByProduct[si.productId] ?? 0,
            },
          )
          .toList(),
    });
  }

  Future<Response> _getSecurityQuestionsHandler(Request request) async {
    final authError = _ensureToken(request);
    if (authError != null) return authError;
    final login = request.url.queryParameters['login']?.trim() ?? '';
    if (login.isEmpty) {
      return _error('validation_error', 'login query param is required', 400);
    }
    final user = await (_db.select(
      _db.users,
    )..where((u) => u.login.equals(login))).getSingleOrNull();
    if (user == null) return _error('not_found', 'User not found', 404);
    final questions =
        await (_db.select(_db.securityQuestions)
              ..where((q) => q.userId.equals(user.id))
              ..orderBy([(q) => OrderingTerm.asc(q.id)]))
            .get();
    return _json({
      'items': questions
          .map((q) => {'id': q.id, 'userId': q.userId, 'question': q.question})
          .toList(),
    });
  }

  Future<Response> _resetWithQuestionsHandler(Request request) async {
    final authError = _ensureToken(request);
    if (authError != null) return authError;
    final body = await _body(request);
    final login = body['login']?.toString() ?? '';
    final newPasswordHash = body['new_password_hash']?.toString() ?? '';
    final answerValues = body['hashed_answers'];
    final hashedAnswers = answerValues is List
        ? answerValues.map((e) => e.toString()).toList()
        : <String>[];

    if (login.isEmpty || newPasswordHash.isEmpty || hashedAnswers.length < 3) {
      return _error(
        'validation_error',
        'login, new_password_hash and 3 hashed_answers are required',
        400,
      );
    }

    final user = await (_db.select(
      _db.users,
    )..where((u) => u.login.equals(login))).getSingleOrNull();
    if (user == null) return _error('not_found', 'User not found', 404);
    final storedQuestions =
        await (_db.select(_db.securityQuestions)
              ..where((q) => q.userId.equals(user.id))
              ..orderBy([(q) => OrderingTerm.asc(q.id)]))
            .get();
    if (storedQuestions.length < 3) {
      return _error(
        'validation_error',
        'Security questions not configured',
        400,
      );
    }

    var correct = 0;
    for (var i = 0; i < 3; i++) {
      if (storedQuestions[i].answer == hashedAnswers[i]) {
        correct++;
      }
    }
    if (correct < 2) {
      return _error(
        'forbidden',
        'At least 2 correct answers are required',
        403,
      );
    }

    await (_db.update(_db.users)..where((u) => u.id.equals(user.id))).write(
      UsersCompanion(passwordHash: Value(newPasswordHash)),
    );
    return _json({'ok': true});
  }

  Future<Response> _resetWithCodeHandler(Request request) async {
    final authError = _ensureToken(request);
    if (authError != null) return authError;
    final body = await _body(request);
    final login = body['login']?.toString() ?? '';
    final resetCode = body['reset_code']?.toString() ?? '';
    final newPasswordHash = body['new_password_hash']?.toString() ?? '';
    if (login.isEmpty || resetCode.isEmpty || newPasswordHash.isEmpty) {
      return _error(
        'validation_error',
        'login, reset_code and new_password_hash are required',
        400,
      );
    }

    final codeRow = await (_db.select(
      _db.settings,
    )..where((s) => s.key.equals('password_reset_code'))).getSingleOrNull();
    final storedCode = codeRow?.value;
    if (storedCode == null ||
        storedCode.trim().toLowerCase() != resetCode.trim().toLowerCase()) {
      return _error('forbidden', 'Invalid reset code', 403);
    }

    final user = await (_db.select(
      _db.users,
    )..where((u) => u.login.equals(login))).getSingleOrNull();
    if (user == null) return _error('not_found', 'User not found', 404);
    await (_db.update(_db.users)..where((u) => u.id.equals(user.id))).write(
      UsersCompanion(passwordHash: Value(newPasswordHash)),
    );
    return _json({'ok': true});
  }

  Future<Response> _getSettingHandler(Request request, String key) async {
    final authError = _ensureToken(request);
    if (authError != null) return authError;
    final row = await (_db.select(
      _db.settings,
    )..where((s) => s.key.equals(key))).getSingleOrNull();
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
    final id = await _db
        .into(_db.clients)
        .insert(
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
    final ok = await _db
        .update(_db.clients)
        .replace(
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
    final count = await (_db.delete(
      _db.clients,
    )..where((c) => c.id.equals(int.parse(id)))).go();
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
    final id = await _db
        .into(_db.suppliers)
        .insert(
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
    final ok = await _db
        .update(_db.suppliers)
        .replace(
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
    final count = await (_db.delete(
      _db.suppliers,
    )..where((c) => c.id.equals(int.parse(id)))).go();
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
    final id = await _db
        .into(_db.products)
        .insert(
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
            isPublic: Value((body['isPublic'] as num?)?.toInt() ?? 0),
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
    final ok = await _db
        .update(_db.products)
        .replace(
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
            isPublic: (body['isPublic'] as num?)?.toInt() ?? 0,
            createdAt: _readDate(body['createdAt']) ?? DateTime.now(),
            updatedAt: _readDate(body['updatedAt']) ?? DateTime.now(),
          ),
        );
    return _json({'updated': ok});
  }

  Future<Response> _deleteProduct(Request request, String id) async {
    final guard = _ensureAdminWrite(request);
    if (guard != null) return guard;
    final count = await (_db.delete(
      _db.products,
    )..where((c) => c.id.equals(int.parse(id)))).go();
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
    final id = await _db
        .into(_db.expenses)
        .insert(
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
    final ok = await _db
        .update(_db.expenses)
        .replace(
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
    final count = await (_db.delete(
      _db.expenses,
    )..where((c) => c.id.equals(int.parse(id)))).go();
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
    final id = await _db
        .into(_db.promotions)
        .insert(
          PromotionsCompanion.insert(
            code: body['code']?.toString() ?? '',
            type: body['type']?.toString() ?? 'pct',
            value: (body['value'] as num?)?.toDouble() ?? 0,
            startDate: _readDate(body['startDate']) ?? DateTime.now(),
            endDate:
                _readDate(body['endDate']) ??
                DateTime.now().add(const Duration(days: 1)),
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
    final ok = await _db
        .update(_db.promotions)
        .replace(
          Promotion(
            id: int.parse(id),
            code: body['code']?.toString() ?? '',
            type: body['type']?.toString() ?? 'pct',
            value: (body['value'] as num?)?.toDouble() ?? 0,
            startDate: _readDate(body['startDate']) ?? DateTime.now(),
            endDate:
                _readDate(body['endDate']) ??
                DateTime.now().add(const Duration(days: 1)),
            active: (body['active'] as num?)?.toInt() ?? 1,
            createdAt: _readDate(body['createdAt']) ?? DateTime.now(),
          ),
        );
    return _json({'updated': ok});
  }

  Future<Response> _deletePromotion(Request request, String id) async {
    final guard = _ensureAdminWrite(request);
    if (guard != null) return guard;
    final count = await (_db.delete(
      _db.promotions,
    )..where((c) => c.id.equals(int.parse(id)))).go();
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
    final id = await _db
        .into(_db.warehouses)
        .insert(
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
    final ok = await _db
        .update(_db.warehouses)
        .replace(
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
    final count = await (_db.delete(
      _db.warehouses,
    )..where((c) => c.id.equals(int.parse(id)))).go();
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
    final id = await _db
        .into(_db.purchaseOrders)
        .insert(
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
    final ok = await _db
        .update(_db.purchaseOrders)
        .replace(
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
    await (_db.delete(
      _db.purchaseOrderItems,
    )..where((i) => i.orderId.equals(orderId))).go();
    final count = await (_db.delete(
      _db.purchaseOrders,
    )..where((o) => o.id.equals(orderId))).go();
    return _json({'deleted': count});
  }

  Future<Response> _listPurchaseOrderItems(Request request, String id) async {
    final authError = _ensureToken(request);
    if (authError != null) return authError;
    final rows = await (_db.select(
      _db.purchaseOrderItems,
    )..where((i) => i.orderId.equals(int.parse(id)))).get();
    return _json({'items': rows.map((e) => e.toJson()).toList()});
  }

  Future<Response> _createPurchaseOrderItem(Request request, String id) async {
    final guard = _ensureAdminWrite(request);
    if (guard != null) return guard;
    final body = await _body(request);
    final itemId = await _db
        .into(_db.purchaseOrderItems)
        .insert(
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
    final ok = await _db
        .update(_db.purchaseOrderItems)
        .replace(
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

  Future<Response> _listSales(Request request) async {
    final authError = _ensureToken(request);
    if (authError != null) return authError;
    final start = _readDate(request.url.queryParameters['start']);
    final end = _readDate(request.url.queryParameters['end']);
    final rows = await (_db.select(
      _db.sales,
    )..orderBy([(t) => OrderingTerm.desc(t.createdAt)])).get();
    final filtered = rows.where((sale) {
      final afterStart = start == null || !sale.createdAt.isBefore(start);
      final beforeEnd = end == null || !sale.createdAt.isAfter(end);
      return afterStart && beforeEnd;
    }).toList();
    return _json({'items': filtered.map((e) => e.toJson()).toList()});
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
    final limit =
        int.tryParse(request.url.queryParameters['limit'] ?? '500') ?? 500;
    final productId = int.tryParse(
      request.url.queryParameters['productId'] ?? '',
    );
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
    final product = await (_db.select(
      _db.products,
    )..where((p) => p.id.equals(productId))).getSingle();
    final newQty = product.qtyStock + qty;
    await (_db.update(_db.products)..where((p) => p.id.equals(productId)))
        .write(ProductsCompanion(qtyStock: Value(newQty)));
    await _db
        .into(_db.stockMovements)
        .insert(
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
    final product = await (_db.select(
      _db.products,
    )..where((p) => p.id.equals(productId))).getSingle();
    final diff = countedQty - product.qtyStock;
    await _db
        .into(_db.inventoryCounts)
        .insert(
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
      await _db
          .into(_db.stockMovements)
          .insert(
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

  Future<Response> _todaySales(Request request) async {
    final authError = _ensureToken(request);
    if (authError != null) return authError;
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final end = start.add(const Duration(days: 1));
    final rows = await _db.select(_db.sales).get();
    final todayRows = rows
        .where((s) => !s.createdAt.isBefore(start) && s.createdAt.isBefore(end))
        .toList();
    final total = todayRows.fold<double>(0, (sum, s) => sum + s.totalTtc);
    return _json({'value': total});
  }

  Future<Response> _todaySalesCount(Request request) async {
    final authError = _ensureToken(request);
    if (authError != null) return authError;
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final end = start.add(const Duration(days: 1));
    final rows = await _db.select(_db.sales).get();
    final count = rows
        .where((s) => !s.createdAt.isBefore(start) && s.createdAt.isBefore(end))
        .length;
    return _json({'value': count});
  }

  Future<Response> _lowStockCount(Request request) async {
    final authError = _ensureToken(request);
    if (authError != null) return authError;
    final products = await _db.select(_db.products).get();
    final count = products.where((p) => p.qtyStock <= p.thresholdAlert).length;
    return _json({'value': count});
  }

  Future<Response> _openCashBalance(Request request) async {
    final authError = _ensureToken(request);
    if (authError != null) return authError;
    final sessions = await (_db.select(
      _db.cashSessions,
    )..where((s) => s.status.equals('open'))).get();
    if (sessions.isEmpty) return _json({'value': 0});
    final session = sessions.first;
    final movements = await (_db.select(
      _db.cashMovements,
    )..where((m) => m.sessionId.equals(session.id))).get();
    var balance = session.openingBalance;
    for (final m in movements) {
      if (m.type == 'in') {
        balance += m.amount;
      } else {
        balance -= m.amount;
      }
    }
    return _json({'value': balance});
  }

  Future<Response> _hasOpenCashSession(Request request) async {
    final authError = _ensureToken(request);
    if (authError != null) return authError;
    final sessions = await (_db.select(
      _db.cashSessions,
    )..where((s) => s.status.equals('open'))).get();
    return _json({'value': sessions.isNotEmpty});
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
    final role = (request.headers['x-electradesk-role'] ?? 'ADMIN')
        .toUpperCase();
    if (role != 'ADMIN' && role != 'MASTER') {
      return _error('forbidden', 'Insufficient privileges', 403);
    }
    return null;
  }

  Map<String, Object?> _sanitizeUser(User user) {
    return {
      'id': user.id,
      'employeeId': user.employeeId,
      'login': user.login,
      'role': user.role,
      'lastLogin': user.lastLogin?.toIso8601String(),
    };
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
    return _json({
      'error': code,
      'message': message,
      'timestamp': DateTime.now().toUtc().toIso8601String(),
    }, statusCode: statusCode);
  }

  Response _json(Map<String, Object?> payload, {int statusCode = 200}) {
    return Response(
      statusCode,
      body: jsonEncode(payload),
      headers: {'content-type': 'application/json'},
    );
  }
}
