import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../utilities/themes.dart';

class BarcodeScannerScreen extends StatefulWidget {
  /// Kasir: false (cepat masuk cart). Stok: true (cek angka dulu).
  final bool requireConfirmation;

  const BarcodeScannerScreen({
    super.key,
    this.requireConfirmation = true,
  });

  @override
  State<BarcodeScannerScreen> createState() => _BarcodeScannerScreenState();
}

class _BarcodeScannerScreenState extends State<BarcodeScannerScreen> {
  bool _done = false;
  bool _confirming = false;
  final Map<String, int> _counts = {};
  DateTime? _windowStartedAt;

  late final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    detectionTimeoutMs: 250,
    facing: CameraFacing.back,
    // Hanya barcode 1D produk — QR sengaja dikecualikan agar tidak salah scan
    formats: const [
      BarcodeFormat.ean13,
      BarcodeFormat.ean8,
      BarcodeFormat.upcA,
      BarcodeFormat.upcE,
      BarcodeFormat.code128,
      BarcodeFormat.code39,
      BarcodeFormat.code93,
      BarcodeFormat.codabar,
      BarcodeFormat.itf,
    ],
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _finish(String code) {
    if (_done || !mounted) return;
    _done = true;
    Navigator.of(context).pop(code);
  }

  void _onDetect(BarcodeCapture capture) {
    if (_done || _confirming) return;
    final codes = capture.barcodes;
    if (codes.isEmpty) return;

    String? raw;
    for (final b in codes) {
      final v = b.rawValue?.trim();
      if (v == null || v.isEmpty) continue;
      if (raw == null || v.length > raw.length) raw = v;
    }
    if (raw == null) return;

    // Kasir: langsung pakai
    if (!widget.requireConfirmation) {
      _finish(raw);
      return;
    }

    // Stok: 2x bacaan sama + dialog konfirmasi
    final now = DateTime.now();
    if (_windowStartedAt == null ||
        now.difference(_windowStartedAt!) > const Duration(milliseconds: 1500)) {
      _windowStartedAt = now;
      _counts.clear();
    }

    _counts[raw] = (_counts[raw] ?? 0) + 1;
    if ((_counts[raw] ?? 0) < 2) {
      if (mounted) setState(() {});
      return;
    }

    _openConfirmDialog(raw);
  }

  Future<void> _openConfirmDialog(String code) async {
    if (_confirming || _done || !mounted) return;
    _confirming = true;

    try {
      await _controller.stop();
    } catch (_) {}

    if (!mounted) return;

    final confirmed = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _BarcodeConfirmDialog(initialCode: code),
    );

    if (!mounted) return;

    if (confirmed != null && confirmed.isNotEmpty) {
      _finish(confirmed);
      return;
    }

    // Scan ulang
    _counts.clear();
    _windowStartedAt = null;
    _confirming = false;
    try {
      await _controller.start();
    } catch (_) {}
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    String? leadingCandidate;
    int leadingCount = 0;
    if (widget.requireConfirmation) {
      _counts.forEach((k, v) {
        if (v > leadingCount) {
          leadingCount = v;
          leadingCandidate = k;
        }
      });
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.requireConfirmation ? 'Scan Barcode (Stok)' : 'Scan Barcode',
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.flash_on),
            onPressed: () => _controller.toggleTorch(),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              width: double.infinity,
              color: Colors.black54,
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.requireConfirmation
                        ? 'Tahan kamera stabil.\nAngka dikonfirmasi dulu sebelum dipakai.'
                        : 'Arahkan ke barcode — langsung masuk keranjang.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white),
                  ),
                  if (leadingCandidate != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Terdeteksi: $leadingCandidate ($leadingCount/2)',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Dialog terpisah supaya TextEditingController hidup bersama lifecycle dialog.
class _BarcodeConfirmDialog extends StatefulWidget {
  final String initialCode;

  const _BarcodeConfirmDialog({required this.initialCode});

  @override
  State<_BarcodeConfirmDialog> createState() => _BarcodeConfirmDialogState();
}

class _BarcodeConfirmDialogState extends State<_BarcodeConfirmDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialCode);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Konfirmasi barcode'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Cocokkan dengan angka di kemasan. Kalau beda, perbaiki manual:',
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9A-Za-z\-]')),
            ],
            decoration: const InputDecoration(
              labelText: 'SKU / Barcode',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Scan ulang'),
        ),
        ElevatedButton(
          onPressed: () {
            final v = _controller.text.trim();
            if (v.isEmpty) return;
            Navigator.of(context).pop(v);
          },
          child: const Text('Pakai'),
        ),
      ],
    );
  }
}
