import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import '../../cubit/settings/settings_cubit.dart';
import '../../cubit/settings/settings_state.dart';
import '../../utilities/themes.dart';
import '../../env.dart';
import '../../services/printer_provider.dart';

class SettingScreen extends StatefulWidget {
  const SettingScreen({super.key});

  @override
  State<SettingScreen> createState() => _SettingScreenState();
}

class _SettingScreenState extends State<SettingScreen> {
  // Store Profile Controllers
  final _storeNameController = TextEditingController();
  final _storeAddressController = TextEditingController();
  final _storePhoneController = TextEditingController();
  String? _logoPath;
  
  // Tax & Currency States
  bool _isTaxEnabled = true;
  double _taxRate = 11.0;
  String _currency = 'Rp';

  // Printer Settings States
  String _printerType = 'none'; // 'bluetooth', 'lan', 'none'
  String _paperSize = '58mm'; // '58mm', '80mm'
  bool _autoPrint = true;
  String? _selectedBluetoothPrinter;
  String? _selectedBluetoothAddress;
  final _lanIpController = TextEditingController(text: '192.168.1.100');
  final _lanPortController = TextEditingController(text: '9100');

  bool _isScanningBluetooth = false;
  List<DiscoveredPrinter> _bluetoothDevices = [];

  // Payment Methods States
  final Map<String, bool> _paymentMethods = {
    'cash': true,
    'qris': true,
    'transfer': false,
    'debit': false,
  };

  // Cash Rounding States
  bool _isCashRoundingEnabled = false;
  String _cashRoundingType = '00 - Ratusan';
  final TextEditingController _cashRoundingValueController = TextEditingController(text: '60');

  String _getRoundingHelperText() {
    final int val = int.tryParse(_cashRoundingValueController.text.trim()) ?? 60;
    final bool isRibuan = _cashRoundingType.contains('000') || _cashRoundingType.toLowerCase().contains('ribuan');
    final int baseDown = 10000;
    final int baseUp = isRibuan ? 11000 : 10100;
    final int exampleVal = 10000 + val;
    final int exampleValPlus = 10000 + val + 1;
    return '$exampleVal menjadi $baseDown; $exampleValPlus menjadi $baseUp';
  }

  @override
  void initState() {
    super.initState();
    // Load current state if already populated
    final settingsState = context.read<SettingsCubit>().state;
    _storeNameController.text = settingsState.storeName;
    _storeAddressController.text = settingsState.storeAddress;
    _storePhoneController.text = settingsState.storePhone;
    _logoPath = settingsState.logoPath;
    _isTaxEnabled = settingsState.isTaxEnabled;
    _taxRate = settingsState.taxRate;
    _currency = settingsState.currency;
    _paymentMethods.clear();
    _paymentMethods.addAll(settingsState.paymentMethods);
    _isCashRoundingEnabled = settingsState.isCashRoundingEnabled;
    _cashRoundingType = settingsState.cashRoundingType;
    _cashRoundingValueController.text = settingsState.cashRoundingValue.toString();
    
    // Fetch fresh settings from server
    context.read<SettingsCubit>().loadSettings();
    _loadPrinterConfig();
  }

  Future<void> _loadPrinterConfig() async {
    final cfg = await PrinterProvider.instance.loadConfig();
    if (!mounted) return;
    setState(() {
      _printerType = cfg.type;
      _selectedBluetoothPrinter = cfg.btName;
      _selectedBluetoothAddress = cfg.btAddress;
      if (cfg.lanIp != null && cfg.lanIp!.isNotEmpty) {
        _lanIpController.text = cfg.lanIp!;
      }
      _lanPortController.text = cfg.lanPort;
      _autoPrint = cfg.autoPrint;
    });
  }

  @override
  void dispose() {
    _storeNameController.dispose();
    _storeAddressController.dispose();
    _storePhoneController.dispose();
    _lanIpController.dispose();
    _lanPortController.dispose();
    _cashRoundingValueController.dispose();
    super.dispose();
  }

  Future<void> _scanBluetoothDevices() async {
    setState(() {
      _isScanningBluetooth = true;
      _bluetoothDevices = [];
    });
    try {
      final devices = await PrinterProvider.instance.scanBluetooth();
      if (!mounted) return;
      setState(() {
        _bluetoothDevices = devices;
        _isScanningBluetooth = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Ditemukan ${devices.length} perangkat.'),
          backgroundColor: AppColors.primary,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isScanningBluetooth = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal scan Bluetooth: $e'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _persistPrinterConfig() async {
    await PrinterProvider.instance.saveConfig(PrinterConfig(
      type: _printerType,
      btName: _selectedBluetoothPrinter,
      btAddress: _selectedBluetoothAddress,
      lanIp: _lanIpController.text.trim(),
      lanPort: _lanPortController.text.trim().isEmpty
          ? '9100'
          : _lanPortController.text.trim(),
      autoPrint: _autoPrint,
    ));
  }

  void _saveSettings() async {
    final storeName = _storeNameController.text.trim();
    final storeAddress = _storeAddressController.text.trim();
    final storePhone = _storePhoneController.text.trim();
    
    if (storeName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nama toko tidak boleh kosong!'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final success = await context.read<SettingsCubit>().saveSettings(
      storeName: storeName,
      storeAddress: storeAddress,
      storePhone: storePhone,
      logoPath: _logoPath ?? '',
      isTaxEnabled: _isTaxEnabled,
      taxRate: _taxRate,
      currency: _currency,
      paymentMethods: Map<String, bool>.from(_paymentMethods),
      isCashRoundingEnabled: _isCashRoundingEnabled,
      cashRoundingType: _cashRoundingType,
      cashRoundingValue: int.tryParse(_cashRoundingValueController.text.trim()) ?? 60,
    );

    await _persistPrinterConfig();

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white),
              SizedBox(width: 8),
              Text('Pengaturan berhasil disimpan!'),
            ],
          ),
          backgroundColor: AppColors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else if (mounted) {
      final errorMsg = context.read<SettingsCubit>().state.errorMessage ?? 'Gagal menyimpan pengaturan.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMsg),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _testPrint() async {
    try {
      await _persistPrinterConfig();
      await PrinterProvider.instance.testPrint();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Test print terkirim.'),
          backgroundColor: AppColors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal test print: $e'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _confirmDeleteAllData() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: AppColors.error),
            SizedBox(width: 8),
            Text('Hapus Semua Data?'),
          ],
        ),
        content: const Text(
          'Tindakan ini akan menghapus seluruh data transaksi dan barang secara permanen dari penyimpanan lokal Anda. Tindakan ini tidak dapat dibatalkan.',
          style: TextStyle(fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal', style: TextStyle(color: AppColors.textLight)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Seluruh data berhasil dibersihkan!'),
                  backgroundColor: AppColors.error,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            child: const Text('Ya, Hapus Semua'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SettingsCubit, SettingsState>(
      listener: (context, state) {
        if (state.status == SettingsStatus.success) {
          _storeNameController.text = state.storeName;
          _storeAddressController.text = state.storeAddress;
          _storePhoneController.text = state.storePhone;
          setState(() {
            _logoPath = state.logoPath;
            _isTaxEnabled = state.isTaxEnabled;
            _taxRate = state.taxRate;
            _currency = state.currency;
            _paymentMethods.clear();
            _paymentMethods.addAll(state.paymentMethods);
            _isCashRoundingEnabled = state.isCashRoundingEnabled;
            _cashRoundingType = state.cashRoundingType;
            _cashRoundingValueController.text = state.cashRoundingValue.toString();
          });
        }
      },
      builder: (context, state) {
        if (state.status == SettingsStatus.loading && _storeNameController.text.isEmpty) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        return DefaultTabController(
          length: 4,
          child: Scaffold(
            appBar: AppBar(
              title: const Text('Pengaturan'),
              actions: [
                IconButton(
                  icon: const Icon(Icons.screen_rotation, color: AppColors.textDark),
                  onPressed: () {
                    final isPortrait = MediaQuery.of(context).orientation == Orientation.portrait;
                    if (isPortrait) {
                      SystemChrome.setPreferredOrientations([
                        DeviceOrientation.landscapeLeft,
                        DeviceOrientation.landscapeRight,
                      ]);
                    } else {
                      SystemChrome.setPreferredOrientations([
                        DeviceOrientation.portraitUp,
                        DeviceOrientation.portraitDown,
                      ]);
                    }
                  },
                ),
              ],
              bottom: const TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                labelColor: AppColors.primary,
                unselectedLabelColor: AppColors.textLight,
                indicatorColor: AppColors.primary,
                indicatorWeight: 3,
                labelStyle: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                tabs: [
                  Tab(icon: Icon(Icons.storefront), text: 'Profil Toko'),
                  Tab(icon: Icon(Icons.print), text: 'Printer'),
                  Tab(icon: Icon(Icons.payment), text: 'Pembayaran'),
                  Tab(icon: Icon(Icons.dns), text: 'Sistem & Backup'),
                ],
              ),
            ),
            body: TabBarView(
              children: [
                _buildStoreTab(),
                _buildPrinterTab(),
                _buildPaymentTab(),
                _buildSystemTab(),
              ],
            ),
            bottomNavigationBar: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, -5),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Kembali'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: state.status == SettingsStatus.loading ? null : _saveSettings,
                      child: state.status == SettingsStatus.loading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                            )
                          : const Text('Simpan'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // --- TAB PROFIL TOKO ---
  Widget _buildStoreTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle('Profil Bisnis'),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: Colors.grey.shade200),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  // Logo Upload UI
                  Center(
                    child: Stack(
                      children: [
                        CircleAvatar(
                          radius: 50,
                          backgroundColor: AppColors.primary.withOpacity(0.1),
                          backgroundImage: _logoPath != null && _logoPath!.isNotEmpty
                              ? NetworkImage('${Env.baseUrlImage}$_logoPath')
                              : null,
                          child: _logoPath == null || _logoPath!.isEmpty
                              ? const Icon(Icons.store, size: 50, color: AppColors.primary)
                              : null,
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: CircleAvatar(
                            radius: 18,
                            backgroundColor: AppColors.primary,
                            child: IconButton(
                              icon: const Icon(Icons.camera_alt, size: 14, color: Colors.white),
                              onPressed: () async {
                                try {
                                  final picker = ImagePicker();
                                  final image = await picker.pickImage(source: ImageSource.gallery);
                                  if (image != null) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Mengunggah logo toko...'),
                                        behavior: SnackBarBehavior.floating,
                                      ),
                                    );
                                    final file = File(image.path);
                                    final path = await context.read<SettingsCubit>().uploadLogo(file);
                                    if (path != null) {
                                      setState(() {
                                        _logoPath = path;
                                      });
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text('Logo berhasil diunggah!'),
                                          backgroundColor: AppColors.green,
                                          behavior: SnackBarBehavior.floating,
                                        ),
                                      );
                                    } else {
                                      throw Exception("Gagal mengunggah logo ke server.");
                                    }
                                  }
                                } catch (e) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Error: $e'),
                                      backgroundColor: AppColors.error,
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                }
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  
                  // Store Name Input
                  TextFormField(
                    controller: _storeNameController,
                    decoration: const InputDecoration(
                      labelText: 'Nama Toko',
                      prefixIcon: Icon(Icons.store),
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // Store Phone Input
                  TextFormField(
                    controller: _storePhoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Nomor Telepon',
                      prefixIcon: Icon(Icons.phone),
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // Store Address Input
                  TextFormField(
                    controller: _storeAddressController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Alamat Toko',
                      prefixIcon: Padding(
                        padding: EdgeInsets.only(bottom: 40.0),
                        child: Icon(Icons.location_on),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          
          _buildSectionTitle('Pajak & Mata Uang'),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: Colors.grey.shade200),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text(
                      'Terapkan Pajak (PPN)',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    subtitle: const Text('Secara otomatis menambahkan PPN ke transaksi'),
                    value: _isTaxEnabled,
                    activeColor: AppColors.primary,
                    onChanged: (val) {
                      setState(() {
                        _isTaxEnabled = val;
                      });
                    },
                  ),
                  if (_isTaxEnabled) ...[
                    const Divider(),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Persentase Pajak (%)', style: TextStyle(fontSize: 14)),
                          SizedBox(
                            width: 100,
                            height: 40,
                            child: TextFormField(
                              initialValue: _taxRate.toStringAsFixed(0),
                              keyboardType: TextInputType.number,
                              textAlign: TextAlign.center,
                              decoration: InputDecoration(
                                contentPadding: const EdgeInsets.all(8),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              onChanged: (val) {
                                final double? rate = double.tryParse(val);
                                if (rate != null) {
                                  _taxRate = rate;
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const Divider(),
                  ListTile(
                    title: const Text('Simbol Mata Uang', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    trailing: DropdownButton<String>(
                      value: _currency,
                      underline: const SizedBox(),
                      items: const [
                        DropdownMenuItem(value: 'Rp', child: Text('Rupiah (Rp)')),
                        DropdownMenuItem(value: '\$', child: Text('Dollar (\$)')),
                        DropdownMenuItem(value: '¥', child: Text('Yen (¥)')),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _currency = val;
                          });
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- TAB PRINTER ---
  Widget _buildPrinterTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle('Koneksi Printer'),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: Colors.grey.shade200),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Pilih Jenis Koneksi Printer',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          label: const Center(child: Text('Bluetooth')),
                          selected: _printerType == 'bluetooth',
                          selectedColor: AppColors.primary.withOpacity(0.2),
                          checkmarkColor: AppColors.primary,
                          labelStyle: TextStyle(
                            color: _printerType == 'bluetooth' ? AppColors.primary : AppColors.textLight,
                            fontWeight: FontWeight.bold,
                          ),
                          onSelected: (selected) {
                            if (selected) setState(() => _printerType = 'bluetooth');
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ChoiceChip(
                          label: const Center(child: Text('LAN / Wifi')),
                          selected: _printerType == 'lan',
                          selectedColor: AppColors.primary.withOpacity(0.2),
                          checkmarkColor: AppColors.primary,
                          labelStyle: TextStyle(
                            color: _printerType == 'lan' ? AppColors.primary : AppColors.textLight,
                            fontWeight: FontWeight.bold,
                          ),
                          onSelected: (selected) {
                            if (selected) setState(() => _printerType = 'lan');
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ChoiceChip(
                          label: const Center(child: Text('Tanpa Printer')),
                          selected: _printerType == 'none',
                          selectedColor: AppColors.primary.withOpacity(0.2),
                          checkmarkColor: AppColors.primary,
                          labelStyle: TextStyle(
                            color: _printerType == 'none' ? AppColors.primary : AppColors.textLight,
                            fontWeight: FontWeight.bold,
                          ),
                          onSelected: (selected) {
                            if (selected) setState(() => _printerType = 'none');
                          },
                        ),
                      ),
                    ],
                  ),
                  
                  if (_printerType == 'bluetooth') ...[
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Printer Bluetooth Terdekat',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        _isScanningBluetooth
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                              )
                            : TextButton.icon(
                                icon: const Icon(Icons.refresh, size: 16),
                                label: const Text('Cari Ulang'),
                                onPressed: _scanBluetoothDevices,
                              ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (_bluetoothDevices.isEmpty && !_isScanningBluetooth)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Text(
                          'Belum ada perangkat. Tekan Cari Ulang.',
                          style: TextStyle(color: AppColors.textLight),
                        ),
                      ),
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _bluetoothDevices.length,
                      itemBuilder: (context, index) {
                        final device = _bluetoothDevices[index];
                        final isSelected = _selectedBluetoothAddress == device.address;
                        return Card(
                          elevation: 0,
                          color: isSelected ? AppColors.primary.withOpacity(0.05) : Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: isSelected ? AppColors.primary : Colors.grey.shade200,
                              width: isSelected ? 1.5 : 1,
                            ),
                          ),
                          child: ListTile(
                            leading: Icon(
                              Icons.print,
                              color: isSelected ? AppColors.primary : Colors.grey,
                            ),
                            title: Text(
                              device.name,
                              style: TextStyle(
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              ),
                            ),
                            subtitle: Text(device.address),
                            trailing: isSelected
                                ? const Icon(Icons.check_circle, color: AppColors.primary)
                                : const Icon(Icons.arrow_forward_ios, size: 14),
                            onTap: () {
                              setState(() {
                                _selectedBluetoothPrinter = device.name;
                                _selectedBluetoothAddress = device.address;
                              });
                            },
                          ),
                        );
                      },
                    ),
                  ],

                  if (_printerType == 'lan') ...[
                    const SizedBox(height: 24),
                    const Text(
                      'Masukkan IP Address Printer',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _lanIpController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Printer IP Address',
                        prefixIcon: Icon(Icons.settings_ethernet),
                        hintText: 'e.g. 192.168.1.100',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _lanPortController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Port',
                        hintText: '9100',
                        prefixIcon: Icon(Icons.numbers),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Row(
                      children: [
                        Icon(Icons.info_outline, size: 14, color: AppColors.textLight),
                        SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Pastikan perangkat Anda dan printer terhubung ke jaringan Wi-Fi/LAN yang sama.',
                            style: TextStyle(fontSize: 12, color: AppColors.textLight),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          
          if (_printerType != 'none') ...[
            const SizedBox(height: 24),
            _buildSectionTitle('Konfigurasi Struk'),
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: Colors.grey.shade200),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Column(
                  children: [
                    ListTile(
                      title: const Text('Ukuran Kertas Thermal', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                      trailing: DropdownButton<String>(
                        value: _paperSize,
                        underline: const SizedBox(),
                        items: const [
                          DropdownMenuItem(value: '58mm', child: Text('58 mm (Standar)')),
                          DropdownMenuItem(value: '80mm', child: Text('80 mm (Besar)')),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setState(() {
                              _paperSize = val;
                            });
                          }
                        },
                      ),
                    ),
                    const Divider(),
                    SwitchListTile(
                      title: const Text(
                        'Cetak Otomatis Struk',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      subtitle: const Text('Cetak struk belanja instan saat transaksi selesai'),
                      value: _autoPrint,
                      activeColor: AppColors.primary,
                      onChanged: (val) {
                        setState(() {
                          _autoPrint = val;
                        });
                      },
                    ),
                    const Divider(),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8.0),
                      child: SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _testPrint,
                          icon: const Icon(Icons.print),
                          label: const Text('Cetak Dokumen Percobaan'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // --- TAB METODE PEMBAYARAN ---
  Widget _buildPaymentTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle('Pembulatan Tunai'),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: Colors.grey.shade200),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Aktifkan Pembulatan Tunai',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    subtitle: const Text('Bulatkan total belanja khusus pembayaran tunai'),
                    value: _isCashRoundingEnabled,
                    activeColor: AppColors.primary,
                    onChanged: (val) {
                      setState(() {
                        _isCashRoundingEnabled = val;
                      });
                    },
                  ),
                  if (_isCashRoundingEnabled) ...[
                    const Divider(),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      value: _cashRoundingType,
                      decoration: InputDecoration(
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: '00 - Ratusan',
                          child: Text('00 - Ratusan'),
                        ),
                        DropdownMenuItem(
                          value: '000 - Ribuan',
                          child: Text('000 - Ribuan'),
                        ),
                      ],
                      selectedItemBuilder: (BuildContext context) {
                        return [
                          '00 - Ratusan',
                          '000 - Ribuan',
                        ].map((item) {
                          return Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              item,
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          );
                        }).toList();
                      },
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _cashRoundingType = val;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _cashRoundingValueController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Pembulatan Ke Bawah Tunai',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                      ),
                      onChanged: (val) {
                        setState(() {});
                      },
                    ),
                    const SizedBox(height: 6),
                    Padding(
                      padding: const EdgeInsets.only(left: 4, bottom: 8),
                      child: Text(
                        _getRoundingHelperText(),
                        style: const TextStyle(fontSize: 12, color: AppColors.textLight),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          _buildSectionTitle('Metode Pembayaran Aktif'),
          const Padding(
            padding: EdgeInsets.only(left: 4.0, bottom: 12.0),
            child: Text(
              'Pilih opsi metode pembayaran yang akan ditampilkan pada kasir saat melakukan checkout.',
              style: TextStyle(fontSize: 13, color: AppColors.textLight),
            ),
          ),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: Colors.grey.shade200),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('Tunai (Cash)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    subtitle: const Text('Pembayaran manual menggunakan uang fisik'),
                    value: _paymentMethods['cash']!,
                    activeColor: AppColors.primary,
                    onChanged: (val) {
                      setState(() {
                        _paymentMethods['cash'] = val;
                      });
                    },
                  ),
                  const Divider(),
                  SwitchListTile(
                    title: const Text('QRIS / E-Wallet', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    subtitle: const Text('Opsi QRIS Gopay, OVO, Dana, LinkAja'),
                    value: _paymentMethods['qris']!,
                    activeColor: AppColors.primary,
                    onChanged: (val) {
                      setState(() {
                        _paymentMethods['qris'] = val;
                      });
                    },
                  ),
                  const Divider(),
                  SwitchListTile(
                    title: const Text('Transfer Bank', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    subtitle: const Text('Metode pembayaran melalui transfer rekening bank'),
                    value: _paymentMethods['transfer']!,
                    activeColor: AppColors.primary,
                    onChanged: (val) {
                      setState(() {
                        _paymentMethods['transfer'] = val;
                      });
                    },
                  ),
                  const Divider(),
                  SwitchListTile(
                    title: const Text('Kartu Debit / Kredit', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    subtitle: const Text('Mesin EDC (BCA, Mandiri, BRI, dll)'),
                    value: _paymentMethods['debit']!,
                    activeColor: AppColors.primary,
                    onChanged: (val) {
                      setState(() {
                        _paymentMethods['debit'] = val;
                      });
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- TAB SISTEM & BACKUP ---
  Widget _buildSystemTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle('Cadangkan & Pulihkan Data'),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: Colors.grey.shade200),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: AppColors.primary.withOpacity(0.1),
                        child: const Icon(Icons.cloud_upload, color: AppColors.primary),
                      ),
                      const SizedBox(width: 16),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Cadangkan Data (Backup)',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            Text(
                              'Ekspor seluruh database lokal menjadi berkas backup (.json) ke penyimpanan perangkat.',
                              style: TextStyle(fontSize: 12, color: AppColors.textLight),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary.withOpacity(0.1),
                        foregroundColor: AppColors.primary,
                      ),
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Simulasi pembuatan berkas backup... Berhasil diekspor!'),
                            backgroundColor: AppColors.primary,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      icon: const Icon(Icons.download),
                      label: const Text('Buat Cadangan Baru'),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16.0),
                    child: Divider(),
                  ),
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: AppColors.yellow.withOpacity(0.1),
                        child: const Icon(Icons.cloud_download, color: AppColors.yellow),
                      ),
                      const SizedBox(width: 16),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Pulihkan Data (Restore)',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            Text(
                              'Impor database lokal dari berkas cadangan (.json) yang sebelumnya disimpan.',
                              style: TextStyle(fontSize: 12, color: AppColors.textLight),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.yellow,
                        side: const BorderSide(color: AppColors.yellow),
                      ),
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Simulasi pemilihan berkas restore... Data dipulihkan!'),
                            backgroundColor: AppColors.yellow,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      icon: const Icon(Icons.upload_file),
                      label: const Text('Pilih Berkas Cadangan'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          
          _buildSectionTitle('Zona Bahaya'),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: AppColors.error.withOpacity(0.3)),
            ),
            color: AppColors.error.withOpacity(0.02),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Penghapusan Data Permanen',
                    style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.error, fontSize: 15),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Menghapus seluruh database produk, histori penjualan, laba rugi, dan seluruh pengaturan yang tersimpan.',
                    style: TextStyle(fontSize: 13, color: AppColors.textDark),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.error,
                      ),
                      onPressed: _confirmDeleteAllData,
                      icon: const Icon(Icons.delete_forever),
                      label: const Text('Reset Seluruh Data Aplikasi'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4.0, bottom: 8.0, top: 8.0),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: AppColors.textDark,
        ),
      ),
    );
  }
}
