import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class CameraScannerDialog extends StatefulWidget {
  const CameraScannerDialog({super.key});

  @override
  State<CameraScannerDialog> createState() => _CameraScannerDialogState();
}

class _CameraScannerDialogState extends State<CameraScannerDialog> {
  bool _completed = false;
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Scan caméra'),
      contentPadding: const EdgeInsets.all(12),
      content: SizedBox(
        width: 420,
        height: 360,
        child: MobileScanner(
          controller: _controller,
          onDetect: (capture) {
            if (_completed) return;
            final code = capture.barcodes
                .where((b) => b.rawValue != null && b.rawValue!.trim().isNotEmpty)
                .firstOrNull
                ?.rawValue
                ?.trim();
            if (code == null || code.isEmpty) return;
            _completed = true;
            Navigator.of(context).pop(code);
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: _completed ? null : () => Navigator.of(context).pop(null),
          child: const Text('Annuler'),
        ),
      ],
    );
  }
}

extension FirstOrNullExt<T> on Iterable<T> {
  T? get firstOrNull {
    for (final e in this) {
      return e;
    }
    return null;
  }
}

