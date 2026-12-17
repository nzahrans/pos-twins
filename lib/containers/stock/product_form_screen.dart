import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import '../../utilities/themes.dart';
import '../../models/category_model.dart';
import '../../models/product_model.dart';
import '../../models/product_sell_unit_model.dart';
import '../../cubit/product/product_cubit.dart';
import '../../cubit/dashboard/dashboard_cubit.dart';
import '../../env.dart';
import '../../services/products_provider.dart';
import '../../services/barcode_catalog_provider.dart';

class ProductFormArgs {
  final ProductModel? product;
  final List<CategoryModel> categories;
  final String? prefilledBarcode;
  final String? prefilledName;

  ProductFormArgs({
    this.product,
    required this.categories,
    this.prefilledBarcode,
    this.prefilledName,
  });
}

class _SellUnitEditors {
  final TextEditingController nameCtrl;
  final TextEditingController barcodeCtrl;
  final TextEditingController conversionCtrl;
  final TextEditingController priceCtrl;
  final TextEditingController hppCtrl;
  bool isDefault;

  _SellUnitEditors({
    required this.nameCtrl,
    required this.barcodeCtrl,
    required this.conversionCtrl,
    required this.priceCtrl,
    required this.hppCtrl,
    this.isDefault = false,
  });

  void dispose() {
    nameCtrl.dispose();
    barcodeCtrl.dispose();
    conversionCtrl.dispose();
    priceCtrl.dispose();
    hppCtrl.dispose();
  }
}

class ProductFormScreen extends StatefulWidget {
  const ProductFormScreen({super.key});

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameCtrl;
  late TextEditingController _stockCtrl;
  late TextEditingController _alertStockCtrl;

  int? _selectedCatId;
  String _selectedBaseUnit = 'pcs';
  bool _isInit = false;
  ProductModel? _editingProduct;
  final List<_SellUnitEditors> _unitEditors = [];

  File? _selectedImageFile;
  String? _existingImagePath;
  bool _isUploading = false;
  bool _isLookingUpCatalog = false;
  String? _catalogHint;

  final List<String> _baseUnits = const [
    'pcs',
    'batang',
    'butir',
    'gram',
    'ml',
    'pack',
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isInit) {
      final args = ModalRoute.of(context)?.settings.arguments as ProductFormArgs?;
      _editingProduct = args?.product;

      _nameCtrl = TextEditingController(
        text: _editingProduct?.name ?? args?.prefilledName ?? '',
      );
      _stockCtrl = TextEditingController(
        text: _editingProduct != null ? _editingProduct!.stock.toString() : '',
      );
      _alertStockCtrl = TextEditingController(
        text: _editingProduct != null
            ? _editingProduct!.alertStock.toString()
            : '5',
      );
      // Kategori opsional — jangan auto-pilih kategori pertama
      _selectedCatId = _editingProduct?.categoryId;
      _selectedBaseUnit = _editingProduct?.baseUnit ?? 'pcs';
      _existingImagePath = _editingProduct?.imagePath;

      if (_editingProduct != null && _editingProduct!.sellUnits.isNotEmpty) {
        for (final u in _editingProduct!.sellUnits) {
          _unitEditors.add(_editorFromUnit(u));
        }
      } else {
        _unitEditors.add(_SellUnitEditors(
          nameCtrl: TextEditingController(text: 'pcs'),
          barcodeCtrl: TextEditingController(text: args?.prefilledBarcode ?? ''),
          conversionCtrl: TextEditingController(text: '1'),
          priceCtrl: TextEditingController(),
          hppCtrl: TextEditingController(),
          isDefault: true,
        ));
      }

      _isInit = true;

      // Auto lookup katalog jika barcode ada tapi nama masih kosong
      final barcode = args?.prefilledBarcode?.trim();
      final needLookup = _editingProduct == null &&
          barcode != null &&
          barcode.isNotEmpty &&
          (_nameCtrl.text.trim().isEmpty);
      if (needLookup) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _lookupCatalogForBarcode(barcode);
        });
      }
    }
  }

  Future<void> _lookupCatalogForBarcode(String barcode) async {
    if (_isLookingUpCatalog) return;
    setState(() {
      _isLookingUpCatalog = true;
      _catalogHint = 'Mencari nama produk dari katalog...';
    });

    final result = await BarcodeCatalogProvider.lookup(barcode);
    if (!mounted) return;

    setState(() {
      _isLookingUpCatalog = false;
      if (result?.suggestedName != null) {
        if (_nameCtrl.text.trim().isEmpty) {
          _nameCtrl.text = result!.suggestedName!;
        }
        final extra = <String>[];
        if (result!.brand != null && result.brand!.isNotEmpty) {
          extra.add(result.brand!);
        }
        if (result.quantity != null && result.quantity!.isNotEmpty) {
          extra.add(result.quantity!);
        }
        _catalogHint =
            'Terisi dari ${result.source}${extra.isEmpty ? '' : ' (${extra.join(', ')})'}. '
            'Lengkapi harga & stok, lalu simpan.';
      } else {
        _catalogHint =
            'Barcode belum ditemukan di katalog publik. Isi nama manual.';
      }
    });
  }

  _SellUnitEditors _editorFromUnit(ProductSellUnitModel u) {
    return _SellUnitEditors(
      nameCtrl: TextEditingController(text: u.name),
      barcodeCtrl: TextEditingController(text: u.barcode ?? ''),
      conversionCtrl: TextEditingController(
        text: u.conversionToBase == u.conversionToBase.roundToDouble()
            ? u.conversionToBase.toStringAsFixed(0)
            : u.conversionToBase.toString(),
      ),
      priceCtrl: TextEditingController(text: u.price.toStringAsFixed(0)),
      hppCtrl: TextEditingController(text: u.hpp.toStringAsFixed(0)),
      isDefault: u.isDefault,
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _stockCtrl.dispose();
    _alertStockCtrl.dispose();
    for (final e in _unitEditors) {
      e.dispose();
    }
    super.dispose();
  }

  void _addSellUnit() {
    setState(() {
      _unitEditors.add(_SellUnitEditors(
        nameCtrl: TextEditingController(),
        barcodeCtrl: TextEditingController(),
        conversionCtrl: TextEditingController(text: '1'),
        priceCtrl: TextEditingController(),
        hppCtrl: TextEditingController(),
        isDefault: false,
      ));
    });
  }

  void _removeSellUnit(int index) {
    if (_unitEditors.length <= 1) return;
    setState(() {
      final removed = _unitEditors.removeAt(index);
      final wasDefault = removed.isDefault;
      removed.dispose();
      if (wasDefault && _unitEditors.isNotEmpty) {
        _unitEditors.first.isDefault = true;
      }
    });
  }

  void _setDefaultUnit(int index) {
    setState(() {
      for (var i = 0; i < _unitEditors.length; i++) {
        _unitEditors[i].isDefault = i == index;
      }
    });
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? pickedFile = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (pickedFile != null) {
        setState(() {
          _selectedImageFile = File(pickedFile.path);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal memilih gambar: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  void _showImageSourceDialog() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Galeri'),
              onTap: () {
                Navigator.pop(ctx);
                _pickImage(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Kamera'),
              onTap: () {
                Navigator.pop(ctx);
                _pickImage(ImageSource.camera);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments as ProductFormArgs?;
    final categories = args?.categories ?? <CategoryModel>[];
    final isEdit = _editingProduct != null;

    return Scaffold(
      backgroundColor: AppColors.light,
      appBar: AppBar(
        title: Text(isEdit ? 'Edit Produk' : 'Tambah Produk'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: GestureDetector(
                  onTap: _showImageSourceDialog,
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: _selectedImageFile != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Image.file(_selectedImageFile!, fit: BoxFit.cover),
                          )
                        : (_existingImagePath != null && _existingImagePath!.isNotEmpty)
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: Image.network(
                                  '${Env.baseUrlImage}$_existingImagePath',
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) =>
                                      const Icon(Icons.add_a_photo, size: 40),
                                ),
                              )
                            : const Icon(Icons.add_a_photo, size: 40, color: Colors.grey),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              _buildSectionHeader(title: 'Informasi Produk', icon: Icons.inventory_2_outlined),
              if (_isLookingUpCatalog || _catalogHint != null) ...[
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.primary.withOpacity(0.2)),
                  ),
                  child: Row(
                    children: [
                      if (_isLookingUpCatalog)
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      else
                        const Icon(Icons.info_outline, size: 18, color: AppColors.primary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _catalogHint ?? 'Mencari katalog...',
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: Colors.grey.shade200),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Nama Produk *',
                          prefixIcon: Icon(Icons.label_outlined),
                        ),
                        validator: (v) =>
                            v == null || v.trim().isEmpty ? 'Nama produk wajib diisi' : null,
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<int?>(
                        isExpanded: true,
                        value: _selectedCatId,
                        decoration: const InputDecoration(
                          labelText: 'Kategori Produk (opsional)',
                          helperText: 'Tanpa kategori: produk tidak tampil di kasir',
                          prefixIcon: Icon(Icons.category_outlined),
                        ),
                        items: [
                          const DropdownMenuItem<int?>(
                            value: null,
                            child: Text('Tanpa Kategori'),
                          ),
                          ...categories.map(
                            (cat) => DropdownMenuItem<int?>(
                              value: cat.id,
                              child: Text(cat.name),
                            ),
                          ),
                        ],
                        onChanged: (val) => setState(() => _selectedCatId = val),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              _buildSectionHeader(
                title: 'Stok Dasar',
                icon: Icons.warehouse_outlined,
              ),
              Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: Colors.grey.shade200),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: TextFormField(
                              controller: _stockCtrl,
                              keyboardType: TextInputType.number,
                              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                              decoration: const InputDecoration(
                                labelText: 'Stok (satuan dasar) *',
                                prefixIcon: Icon(Icons.numbers_outlined),
                              ),
                              validator: (v) {
                                if (v == null || v.isEmpty) return 'Stok wajib';
                                if (int.tryParse(v) == null) return 'Angka tidak valid';
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: DropdownButtonFormField<String>(
                              isExpanded: true,
                              value: _baseUnits.contains(_selectedBaseUnit)
                                  ? _selectedBaseUnit
                                  : 'pcs',
                              decoration: const InputDecoration(labelText: 'Satuan dasar'),
                              items: _baseUnits
                                  .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                                  .toList(),
                              onChanged: (val) {
                                if (val != null) setState(() => _selectedBaseUnit = val);
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _alertStockCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        decoration: const InputDecoration(
                          labelText: 'Alert Stok',
                          helperText: 'Muncul sebagai stok menipis bila stok ≤ angka ini',
                          prefixIcon: Icon(Icons.notifications_active_outlined),
                        ),
                        validator: (v) {
                          if (v == null || v.isEmpty) return 'Alert stok wajib';
                          if (int.tryParse(v) == null) return 'Angka tidak valid';
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Contoh: rokok stok dalam batang; beras dalam gram; telur dalam butir.',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: _buildSectionHeader(
                      title: 'Kapasitas Jual',
                      icon: Icons.sell_outlined,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _addSellUnit,
                    icon: const Icon(Icons.add),
                    label: const Text('Tambah'),
                  ),
                ],
              ),
              ...List.generate(_unitEditors.length, (index) {
                final ed = _unitEditors[index];
                return Card(
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: ed.isDefault
                          ? AppColors.primary.withOpacity(0.5)
                          : Colors.grey.shade200,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Kapasitas ${index + 1}',
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                            if (ed.isDefault)
                              const Chip(
                                label: Text('Default', style: TextStyle(fontSize: 11)),
                                visualDensity: VisualDensity.compact,
                              )
                            else
                              TextButton(
                                onPressed: () => _setDefaultUnit(index),
                                child: const Text('Jadikan default'),
                              ),
                            if (_unitEditors.length > 1)
                              IconButton(
                                icon: const Icon(Icons.delete_outline, color: AppColors.error),
                                onPressed: () => _removeSellUnit(index),
                              ),
                          ],
                        ),
                        TextFormField(
                          controller: ed.nameCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Nama kapasitas *',
                            hintText: 'Batangan / Bungkus / 1/4 kg',
                          ),
                          validator: (v) =>
                              v == null || v.trim().isEmpty ? 'Wajib diisi' : null,
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: ed.barcodeCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Barcode / SKU',
                            prefixIcon: Icon(Icons.qr_code),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: ed.conversionCtrl,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                decoration: InputDecoration(
                                  labelText: 'Isi (→ $_selectedBaseUnit)',
                                  hintText: '20',
                                ),
                                validator: (v) {
                                  final n = double.tryParse(v ?? '');
                                  if (n == null || n <= 0) return 'Harus > 0';
                                  return null;
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextFormField(
                                controller: ed.hppCtrl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'HPP *',
                                  prefixText: 'Rp ',
                                ),
                                validator: (v) =>
                                    double.tryParse(v ?? '') == null ? 'Invalid' : null,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextFormField(
                                controller: ed.priceCtrl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Harga *',
                                  prefixText: 'Rp ',
                                ),
                                validator: (v) =>
                                    double.tryParse(v ?? '') == null ? 'Invalid' : null,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _isUploading ? null : _saveProduct,
                  icon: _isUploading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.save),
                  label: Text(
                    _isUploading
                        ? 'Mengunggah...'
                        : (isEdit ? 'Simpan Perubahan' : 'Tambah Produk'),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader({required String title, required IconData icon}) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.primary),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.textDark,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _saveProduct() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_unitEditors.any((e) => e.isDefault)) {
      _unitEditors.first.isDefault = true;
    }

    setState(() => _isUploading = true);

    String? imagePathToSave = _existingImagePath;
    if (_selectedImageFile != null) {
      final uploadedPath = await ProductsProvider.uploadImage(_selectedImageFile!);
      if (uploadedPath == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Gagal mengunggah gambar.'),
              backgroundColor: AppColors.error,
            ),
          );
          setState(() => _isUploading = false);
        }
        return;
      }
      imagePathToSave = uploadedPath;
    }

    final sellUnits = <ProductSellUnitModel>[];
    for (var i = 0; i < _unitEditors.length; i++) {
      final ed = _unitEditors[i];
      sellUnits.add(ProductSellUnitModel(
        name: ed.nameCtrl.text.trim(),
        barcode: ed.barcodeCtrl.text.trim().isEmpty ? null : ed.barcodeCtrl.text.trim(),
        conversionToBase: double.parse(ed.conversionCtrl.text),
        price: double.parse(ed.priceCtrl.text),
        hpp: double.parse(ed.hppCtrl.text),
        isDefault: ed.isDefault,
        sortOrder: i,
      ));
    }

    final def = sellUnits.firstWhere((u) => u.isDefault, orElse: () => sellUnits.first);
    final prod = ProductModel(
      id: _editingProduct?.id,
      name: _nameCtrl.text.trim(),
      sku: def.barcode,
      hpp: def.hpp,
      price: def.price,
      stock: int.parse(_stockCtrl.text),
      alertStock: int.parse(_alertStockCtrl.text),
      categoryId: _selectedCatId,
      imagePath: imagePathToSave,
      unit: def.name,
      baseUnit: _selectedBaseUnit,
      sellUnits: sellUnits,
    );

    if (!mounted) return;

    if (_editingProduct != null) {
      await context.read<ProductCubit>().editProduct(prod);
    } else {
      await context.read<ProductCubit>().addProduct(prod);
    }

    if (!mounted) return;
    context.read<DashboardCubit>().loadDashboard();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _editingProduct != null
              ? 'Produk "${prod.name}" berhasil diperbarui!'
              : 'Produk "${prod.name}" berhasil ditambahkan!',
        ),
      ),
    );
    Navigator.pop(context);
  }
}
