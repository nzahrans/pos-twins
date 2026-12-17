import 'dart:async';
import 'dart:io';
import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:flutter_pos_printer_platform_image_3/flutter_pos_printer_platform_image_3.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/transaction_detail_model.dart';
import '../models/transaction_model.dart';
import '../utilities/currency_format.dart';
import 'settings_provider.dart';

class PrinterConfig {
  final String type; // bluetooth | lan | none
  final String? btName;
  final String? btAddress;
  final String? lanIp;
  final String lanPort;
  final bool autoPrint;

  const PrinterConfig({
    this.type = 'none',
    this.btName,
    this.btAddress,
    this.lanIp,
    this.lanPort = '9100',
    this.autoPrint = true,
  });

  bool get isEnabled => type != 'none';
}

class DiscoveredPrinter {
  final String name;
  final String address;
  final PrinterType type;

  DiscoveredPrinter({
    required this.name,
    required this.address,
    required this.type,
  });
}

class PrinterProvider {
  PrinterProvider._();
  static final PrinterProvider instance = PrinterProvider._();

  final PrinterManager _manager = PrinterManager.instance;
  StreamSubscription? _scanSub;

  Future<PrinterConfig> loadConfig() async {
    final prefs = await SharedPreferences.getInstance();
    return PrinterConfig(
      type: prefs.getString('printer_type') ?? 'none',
      btName: prefs.getString('printer_bt_name'),
      btAddress: prefs.getString('printer_bt_address'),
      lanIp: prefs.getString('printer_lan_ip'),
      lanPort: prefs.getString('printer_lan_port') ?? '9100',
      autoPrint: prefs.getBool('printer_auto_print') ?? true,
    );
  }

  Future<void> saveConfig(PrinterConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('printer_type', config.type);
    await prefs.setString('printer_bt_name', config.btName ?? '');
    await prefs.setString('printer_bt_address', config.btAddress ?? '');
    await prefs.setString('printer_lan_ip', config.lanIp ?? '');
    await prefs.setString('printer_lan_port', config.lanPort);
    await prefs.setBool('printer_auto_print', config.autoPrint);

    await SettingsProvider.updateSettings({
      'printer_type': config.type,
      'printer_bt_name': config.btName ?? '',
      'printer_bt_address': config.btAddress ?? '',
      'printer_lan_ip': config.lanIp ?? '',
      'printer_lan_port': config.lanPort,
    });
  }

  Future<List<DiscoveredPrinter>> scanBluetooth({
    Duration timeout = const Duration(seconds: 4),
  }) async {
    final found = <DiscoveredPrinter>[];
    final seen = <String>{};

    await _scanSub?.cancel();
    _scanSub = _manager.discovery(type: PrinterType.bluetooth).listen((device) {
      final addr = device.address ?? '';
      if (addr.isEmpty || seen.contains(addr)) return;
      seen.add(addr);
      found.add(DiscoveredPrinter(
        name: device.name.isEmpty ? 'Printer' : device.name,
        address: addr,
        type: PrinterType.bluetooth,
      ));
    });

    await Future.delayed(timeout);
    await _scanSub?.cancel();
    _scanSub = null;
    return found;
  }

  Future<List<int>> buildReceiptBytes({
    required TransactionModel transaction,
    required List<TransactionDetailModel> details,
    required Map<String, dynamic> store,
    PaperSize paper = PaperSize.mm58,
  }) async {
    final profile = await CapabilityProfile.load();
    final generator = Generator(paper, profile);
    final bytes = <int>[];

    final storeName = (store['store_name'] ?? 'Warung Twins').toString();
    final storeAddress = (store['store_address'] ?? '').toString();
    final storePhone = (store['store_phone'] ?? '').toString();
    final dateStr = DateFormat('dd/MM/yyyy HH:mm').format(
      transaction.paymentTime ?? transaction.createdAt,
    );

    bytes.addAll(generator.reset());
    bytes.addAll(generator.text(
      storeName,
      styles: const PosStyles(align: PosAlign.center, bold: true, height: PosTextSize.size2),
    ));
    if (storeAddress.isNotEmpty) {
      bytes.addAll(generator.text(storeAddress, styles: const PosStyles(align: PosAlign.center)));
    }
    if (storePhone.isNotEmpty) {
      bytes.addAll(generator.text(storePhone, styles: const PosStyles(align: PosAlign.center)));
    }
    bytes.addAll(generator.hr());
    bytes.addAll(generator.text('No: ${transaction.invoiceNo}'));
    bytes.addAll(generator.text(dateStr));
    if (transaction.customerName != null && transaction.customerName!.isNotEmpty) {
      bytes.addAll(generator.text('Pelanggan: ${transaction.customerName}'));
    }
    bytes.addAll(generator.hr());

    for (final item in details) {
      final unit = (item.sellUnitName != null && item.sellUnitName!.isNotEmpty)
          ? ' (${item.sellUnitName})'
          : '';
      bytes.addAll(generator.text('${item.productName}$unit'));
      bytes.addAll(generator.row([
        PosColumn(
          text: '${item.qty} x ${CurrencyFormatter.format(item.price)}',
          width: 7,
        ),
        PosColumn(
          text: CurrencyFormatter.format(item.total),
          width: 5,
          styles: const PosStyles(align: PosAlign.right),
        ),
      ]));
    }

    bytes.addAll(generator.hr());
    bytes.addAll(generator.row([
      PosColumn(text: 'Subtotal', width: 6),
      PosColumn(
        text: CurrencyFormatter.format(transaction.subtotal),
        width: 6,
        styles: const PosStyles(align: PosAlign.right),
      ),
    ]));
    if (transaction.discount > 0) {
      bytes.addAll(generator.row([
        PosColumn(text: 'Diskon', width: 6),
        PosColumn(
          text: '-${CurrencyFormatter.format(transaction.discount)}',
          width: 6,
          styles: const PosStyles(align: PosAlign.right),
        ),
      ]));
    }
    if (transaction.tax > 0) {
      bytes.addAll(generator.row([
        PosColumn(text: 'Pajak', width: 6),
        PosColumn(
          text: CurrencyFormatter.format(transaction.tax),
          width: 6,
          styles: const PosStyles(align: PosAlign.right),
        ),
      ]));
    }
    if (transaction.rounding != 0) {
      bytes.addAll(generator.row([
        PosColumn(text: 'Pembulatan', width: 6),
        PosColumn(
          text: CurrencyFormatter.format(transaction.rounding),
          width: 6,
          styles: const PosStyles(align: PosAlign.right),
        ),
      ]));
    }
    bytes.addAll(generator.row([
      PosColumn(
        text: 'TOTAL',
        width: 6,
        styles: const PosStyles(bold: true),
      ),
      PosColumn(
        text: CurrencyFormatter.format(transaction.total),
        width: 6,
        styles: const PosStyles(align: PosAlign.right, bold: true),
      ),
    ]));
    bytes.addAll(generator.row([
      PosColumn(text: 'Bayar (${transaction.paymentMethod})', width: 6),
      PosColumn(
        text: CurrencyFormatter.format(transaction.paidAmount),
        width: 6,
        styles: const PosStyles(align: PosAlign.right),
      ),
    ]));
    bytes.addAll(generator.row([
      PosColumn(text: 'Kembali', width: 6),
      PosColumn(
        text: CurrencyFormatter.format(transaction.changeAmount),
        width: 6,
        styles: const PosStyles(align: PosAlign.right),
      ),
    ]));
    bytes.addAll(generator.hr());
    bytes.addAll(generator.text(
      'Terima kasih',
      styles: const PosStyles(align: PosAlign.center),
    ));
    bytes.addAll(generator.feed(2));
    bytes.addAll(generator.cut());
    return bytes;
  }

  PrinterType _typeOf(PrinterConfig config) {
    return config.type == 'lan' ? PrinterType.network : PrinterType.bluetooth;
  }

  Future<void> _connect(PrinterConfig config) async {
    if (config.type == 'bluetooth') {
      if (config.btAddress == null || config.btAddress!.isEmpty) {
        throw Exception('Printer Bluetooth belum dipilih');
      }
      // Putuskan koneksi lama dulu agar tidak bentrok
      try {
        await _manager.disconnect(type: PrinterType.bluetooth);
      } catch (_) {}
      await Future.delayed(const Duration(milliseconds: 300));

      final ok = await _manager.connect(
        type: PrinterType.bluetooth,
        model: BluetoothPrinterInput(
          name: config.btName ?? 'Printer',
          address: config.btAddress!,
          isBle: false,
          autoConnect: true,
        ),
      );
      if (!ok) {
        throw Exception('Gagal konek Bluetooth ke ${config.btName ?? config.btAddress}');
      }
      // Tunggu socket siap
      await Future.delayed(const Duration(milliseconds: 800));
    } else if (config.type == 'lan') {
      if (config.lanIp == null || config.lanIp!.isEmpty) {
        throw Exception('IP printer LAN belum diisi');
      }
      final port = int.tryParse(config.lanPort) ?? 9100;
      try {
        await _manager.disconnect(type: PrinterType.network);
      } catch (_) {}
      final ok = await _manager.connect(
        type: PrinterType.network,
        model: TcpPrinterInput(
          ipAddress: config.lanIp!,
          port: port,
        ),
      );
      if (!ok) {
        throw Exception('Gagal konek LAN ke ${config.lanIp}:$port');
      }
    } else {
      throw Exception('Printer tidak aktif');
    }
  }

  Future<void> _send(PrinterConfig config, List<int> bytes) async {
    final type = _typeOf(config);
    final ok = await _manager.send(type: type, bytes: bytes);
    if (!ok) {
      throw Exception('Gagal mengirim data ke printer');
    }
  }

  Future<void> _disconnect(PrinterConfig config) async {
    try {
      await _manager.disconnect(type: _typeOf(config));
    } catch (_) {}
  }

  Future<void> testPrint() async {
    final config = await loadConfig();
    if (!config.isEnabled) throw Exception('Pilih jenis printer dulu');

    final profile = await CapabilityProfile.load();
    final generator = Generator(PaperSize.mm58, profile);
    final bytes = <int>[];
    bytes.addAll(generator.text(
      'TEST PRINT',
      styles: const PosStyles(align: PosAlign.center, bold: true),
    ));
    bytes.addAll(generator.text(
      DateFormat('dd/MM/yyyy HH:mm:ss').format(DateTime.now()),
      styles: const PosStyles(align: PosAlign.center),
    ));
    bytes.addAll(generator.text('posTWINS siap mencetak'));
    bytes.addAll(generator.feed(2));
    bytes.addAll(generator.cut());

    try {
      await _connect(config);
      await _send(config, bytes);
    } finally {
      await _disconnect(config);
    }
  }

  Future<void> printTransaction({
    required TransactionModel transaction,
    required List<TransactionDetailModel> details,
    Map<String, dynamic>? storeSettings,
  }) async {
    final config = await loadConfig();
    if (!config.isEnabled) return;

    Map<String, dynamic> store = storeSettings ?? {};
    if (store.isEmpty) {
      store = await SettingsProvider.getSettings() ?? {};
    }

    final bytes = await buildReceiptBytes(
      transaction: transaction,
      details: details,
      store: store,
    );

    try {
      await _connect(config);
      await _send(config, bytes);
    } finally {
      await _disconnect(config);
    }
  }

  /// Desktop/web fallback: no-op connect check
  bool get isMobilePlatform => Platform.isAndroid || Platform.isIOS;
}
