import 'package:electradesk/core/catalog/catalog_server_service.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/l10n/app_localizations.dart';
import 'package:electradesk/shared/widgets/app_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

class CatalogAdminPage extends StatefulWidget {
  const CatalogAdminPage({super.key});

  @override
  State<CatalogAdminPage> createState() => _CatalogAdminPageState();
}

class _CatalogAdminPageState extends State<CatalogAdminPage> {
  CatalogServerService get _svc => getIt<CatalogServerService>();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final running = _svc.isRunning;
    String? url;
    if (running) {
      url = 'http://${_svc.host}:${_svc.port}/catalog';
    }
    final token = _svc.token;
    final shareUrl =
        (url == null || token == null || token.isEmpty) ? null : '$url?t=$token';
    final tunnel = _svc.tunnelUrl;
    final tunnelRunning = _svc.isTunnelRunning;

    return AppScaffold(
      title: 'Catalogue', // l10n-exempt
      actions: [
        IconButton(
          tooltip: l10n.refresh,
          onPressed: () => setState(() {}),
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Catalogue public (local)',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          url ?? 'Arrêté',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        if (shareUrl != null) ...[
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              FilledButton.tonalIcon(
                                onPressed: () async {
                                  await Clipboard.setData(
                                    ClipboardData(text: shareUrl),
                                  );
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Lien copié')),
                                  );
                                },
                                icon: const Icon(Icons.copy_rounded),
                                label: const Text('Copier le lien'), // l10n-exempt
                              ),
                              OutlinedButton.icon(
                                onPressed: () async {
                                  await showDialog<void>(
                                    context: context,
                                    builder: (_) => AlertDialog(
                                      title: const Text('QR Code'), // l10n-exempt
                                      content: SizedBox(
                                        width: 260,
                                        height: 260,
                                        child: QrImageView(
                                          data: shareUrl,
                                          version: QrVersions.auto,
                                        ),
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () => Navigator.pop(context),
                                          child: Text(l10n.close),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.qr_code_2_rounded),
                                label: const Text('QR'), // l10n-exempt
                              ),
                            ],
                          ),
                        ],
                        if (tunnelRunning && tunnel == null) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Tunnel en cours de démarrage…',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                        if (tunnel != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            tunnel,
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  FilledButton.icon(
                    onPressed: running
                        ? null
                        : () async {
                            await _svc.start();
                            if (!mounted) return;
                            setState(() {});
                          },
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Démarrer'), // l10n-exempt
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: !running
                        ? null
                        : () async {
                            await _svc.stop();
                            if (!mounted) return;
                            setState(() {});
                          },
                    icon: const Icon(Icons.stop_rounded),
                    label: const Text('Arrêter'), // l10n-exempt
                  ),
                  const SizedBox(width: 8),
                  FilledButton.tonalIcon(
                    onPressed: _svc.isTunnelRunning
                        ? null
                        : () async {
                            await _svc.startQuickTunnel();
                            if (!mounted) return;
                            setState(() {});
                          },
                    icon: const Icon(Icons.public_rounded),
                    label: const Text('Tunnel'), // l10n-exempt
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: !_svc.isTunnelRunning
                        ? null
                        : () async {
                            await _svc.stopTunnel();
                            if (!mounted) return;
                            setState(() {});
                          },
                    child: const Text('Stop tunnel'), // l10n-exempt
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Sécurité',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            'Le catalogue est protégé par un token en query `t=`. Il n’est pas exposé publiquement tant que vous ne mettez pas en place un tunnel.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

