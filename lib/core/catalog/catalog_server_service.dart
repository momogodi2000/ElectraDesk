import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:mime/mime.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_router/shelf_router.dart';
import 'package:uuid/uuid.dart';

class CatalogServerService {
  CatalogServerService(this._db);

  final AppDatabase _db;
  HttpServer? _server;
  String _token = '';
  Process? _tunnel;
  String? _tunnelUrl;

  bool get isRunning => _server != null;
  int? get port => _server?.port;
  String? get host => _server?.address.address;
  bool get isTunnelRunning => _tunnel != null;
  String? get tunnelUrl => _tunnelUrl;
  String? get token => _token.isEmpty ? null : _token;

  Future<void> start({
    String bindHost = '127.0.0.1',
    int bindPort = 8099,
  }) async {
    if (_server != null) return;
    _token = await _ensureToken();

    final router = Router()
      ..get('/catalog', _catalogHome)
      ..get('/p/<id>', _productPage)
      ..get('/img/<id>', _imageHandler);

    final handler = const Pipeline()
        .addMiddleware(logRequests())
        .addHandler(router.call);

    _server = await shelf_io.serve(handler, bindHost, bindPort);
  }

  Future<void> stop() async {
    final s = _server;
    _server = null;
    if (s != null) await s.close(force: true);
  }

  Future<void> startQuickTunnel() async {
    if (_tunnel != null) return;
    if (_server == null) {
      await start();
    }
    // If cloudflared is not installed, fail fast (UI can display URL as null).
    if (!await _isCloudflaredAvailable()) {
      return;
    }
    final local = 'http://${host ?? '127.0.0.1'}:${port ?? 8099}';
    _tunnelUrl = null;
    final proc = await Process.start(
      'cloudflared',
      ['tunnel', '--url', local],
      runInShell: true,
    );
    _tunnel = proc;

    proc.stdout.transform(utf8.decoder).listen((chunk) {
      final match =
          RegExp(r'https://[a-z0-9\\-]+\\.trycloudflare\\.com', caseSensitive: false)
              .firstMatch(chunk);
      if (match != null) {
        _tunnelUrl = match.group(0);
      }
    });
    proc.stderr.transform(utf8.decoder).listen((_) {});
    proc.exitCode.whenComplete(() {
      _tunnel = null;
    });
  }

  Future<void> stopTunnel() async {
    final p = _tunnel;
    _tunnel = null;
    _tunnelUrl = null;
    if (p != null) {
      p.kill(ProcessSignal.sigterm);
    }
  }

  Future<bool> _isCloudflaredAvailable() async {
    try {
      final res = await Process.run('cloudflared', ['--version'], runInShell: true);
      return res.exitCode == 0;
    } catch (_) {
      return false;
    }
  }

  Future<String> _ensureToken() async {
    const key = 'catalog_token';
    final row =
        await (_db.select(_db.settings)..where((s) => s.key.equals(key)))
            .getSingleOrNull();
    final existing = row?.value.trim();
    if (existing != null && existing.isNotEmpty) return existing;
    final token = const Uuid().v4().replaceAll('-', '');
    await _db.into(_db.settings).insertOnConflictUpdate(
          SettingsCompanion.insert(key: key, value: token),
        );
    return token;
  }

  Response? _ensureTokenQuery(Request request) {
    final incoming = request.url.queryParameters['t'] ?? '';
    if (_token.isEmpty || incoming != _token) {
      return Response.forbidden(jsonEncode({'error': 'forbidden'}), headers: {
        'content-type': 'application/json',
      });
    }
    return null;
  }

  Future<Response> _catalogHome(Request request) async {
    final auth = _ensureTokenQuery(request);
    if (auth != null) return auth;

    final q = (request.url.queryParameters['q'] ?? '').trim().toLowerCase();
    final query = _db.select(_db.products)
      ..where((p) => p.status.equals('actif') & p.isPublic.equals(1))
      ..orderBy([(p) => OrderingTerm.asc(p.designation)])
      ..limit(200);
    final products = await query.get();
    final filtered = q.isEmpty
        ? products
        : products
            .where((p) =>
                p.designation.toLowerCase().contains(q) ||
                p.brand.toLowerCase().contains(q) ||
                p.model.toLowerCase().contains(q))
            .toList();

    final body = (StringBuffer()
          ..writeln('<form method="get" action="/catalog">')
          ..writeln('<input type="hidden" name="t" value="${htmlEscape.convert(_token)}" />')
          ..writeln('<input name="q" value="${htmlEscape.convert(q)}" placeholder="Recherche" />')
          ..writeln('<button type="submit">OK</button>')
          ..writeln('</form>')
          ..writeln('<div class="grid">')
          ..writeAll(filtered.map((p) {
            final price = p.salePriceTtc.toStringAsFixed(0);
            final safe = htmlEscape.convert('${p.brand} ${p.designation}');
            return '''
<a class="card" href="/p/${p.id}?t=${htmlEscape.convert(_token)}">
  <div class="card-title">$safe</div>
  <div class="card-sub">${htmlEscape.convert(p.model)}</div>
  <div class="card-price">$price</div>
</a>
''';
          }))
          ..writeln('</div>'))
        .toString();

    final html = _layout(
      title: 'Catalogue',
      body: body,
    );

    return Response.ok(html, headers: {'content-type': 'text/html; charset=utf-8'});
  }

  Future<Response> _productPage(Request request, String id) async {
    final auth = _ensureTokenQuery(request);
    if (auth != null) return auth;
    final productId = int.tryParse(id);
    if (productId == null) return Response.notFound('Not found');

    final p = await (_db.select(_db.products)
          ..where((p) => p.id.equals(productId) & p.isPublic.equals(1)))
        .getSingleOrNull();
    if (p == null) return Response.notFound('Not found');

    final images = await (_db.select(_db.productImages)
          ..where((i) => i.productId.equals(p.id))
          ..orderBy([(i) => OrderingTerm.asc(i.orderIndex)]))
        .get();

    final hero = images.isEmpty
        ? ''
        : '<img class="hero" src="/img/${images.first.id}?t=${htmlEscape.convert(_token)}" alt="" />';

    final html = _layout(
      title: '${p.brand} ${p.designation}',
      body: '''
<a class="back" href="/catalog?t=${htmlEscape.convert(_token)}">← Catalogue</a>
$hero
<h1>${htmlEscape.convert(p.brand)} ${htmlEscape.convert(p.designation)}</h1>
<div class="meta">${htmlEscape.convert(p.model)}</div>
<div class="price">${p.salePriceTtc.toStringAsFixed(0)}</div>
${p.specs == null || p.specs!.trim().isEmpty ? '' : '<pre class="specs">${htmlEscape.convert(p.specs!)}</pre>'}
''',
    );

    return Response.ok(html, headers: {'content-type': 'text/html; charset=utf-8'});
  }

  Future<Response> _imageHandler(Request request, String id) async {
    final auth = _ensureTokenQuery(request);
    if (auth != null) return auth;
    final imageId = int.tryParse(id);
    if (imageId == null) return Response.notFound('Not found');

    final row = await (_db.select(_db.productImages)
          ..where((i) => i.id.equals(imageId)))
        .getSingleOrNull();
    if (row == null) return Response.notFound('Not found');

    final file = File(row.path);
    if (!await file.exists()) return Response.notFound('Not found');
    final bytes = await file.readAsBytes();
    final mime = lookupMimeType(row.path) ?? 'application/octet-stream';
    return Response.ok(bytes, headers: {
      'content-type': mime,
      'cache-control': 'public, max-age=3600',
    });
  }

  String _layout({required String title, required String body}) {
    final safeTitle = htmlEscape.convert(title);
    return '''
<!doctype html>
<html lang="fr">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>$safeTitle</title>
  <style>
    :root { color-scheme: light; }
    body { font-family: system-ui, -apple-system, Segoe UI, sans-serif; margin: 20px; }
    .grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(220px, 1fr)); gap: 12px; margin-top: 14px; }
    .card { display: block; padding: 14px; border: 1px solid #e5e7eb; border-radius: 14px; text-decoration: none; color: inherit; background: #fff; }
    .card:hover { border-color: #cbd5e1; box-shadow: 0 10px 30px rgba(0,0,0,.06); }
    .card-title { font-weight: 700; }
    .card-sub { color: #475569; margin-top: 6px; font-size: 13px; }
    .card-price { margin-top: 10px; font-weight: 800; }
    .back { display: inline-block; margin-bottom: 12px; color: #0f172a; text-decoration: none; }
    .hero { width: 100%; max-width: 520px; border-radius: 16px; border: 1px solid #e5e7eb; margin: 12px 0; }
    .meta { color: #475569; }
    .price { margin-top: 10px; font-size: 22px; font-weight: 900; }
    .specs { margin-top: 14px; padding: 12px; border-radius: 14px; background: #f8fafc; border: 1px solid #e5e7eb; white-space: pre-wrap; }
    input { padding: 10px 12px; border-radius: 12px; border: 1px solid #e5e7eb; width: min(520px, 100%); }
    button { padding: 10px 12px; border-radius: 12px; border: 1px solid #0f172a; background: #0f172a; color: #fff; margin-left: 8px; }
  </style>
</head>
<body>
  $body
</body>
</html>
''';
  }
}

