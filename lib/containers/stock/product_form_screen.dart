import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import '../../utilities/themes.dart';
import '../../models/category_model.dart';
import '../../models/product_model.dart';
import '../../cubit/product/product_cubit.dart';
import '../../cubit/dashboard/dashboard_cubit.dart';
import '../../env.dart';
import '../../services/products_provider.dart';

class ProductFormArgs {
  final ProductModel? product;
  final List<CategoryModel> categories;

  ProductFormArgs({this.product, required this.categories});
}

class ProductFormScreen extends StatefulWidget {
  const ProductFormScreen({super.key});

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameCtrl;
  late TextEditingController _skuCtrl;
  late TextEditingController _hppCtrl;
  late TextEditingController _priceCtrl;
  late TextEditingController _stockCtrl;

  int? _selectedCatId;
  String _selectedUnit = 'pcs';
  bool _isInit = false;
  ProductModel? _editingProduct;

  File? _selectedImageFile;
  String? _existingImagePath;
  bool _isUploading = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isInit) {
      final args = ModalRoute.of(context)?.settings.arguments as ProductFormArgs?;
      final categories = args?.categories ?? [];
      _editingProduct = args?.product;

      _nameCtrl = TextEditingController(text: _editingProduct?.name ?? '');
      _skuCtrl = TextEditingController(text: _editingProduct?.sku ?? '');
      _hppCtrl = TextEditingController(
          text: _editingProduct != null ? _editingProduct!.hpp.toStringAsFixed(0) : '');
      _priceCtrl = TextEditingController(
          text: _editingProduct != null ? _editingProduct!.price.toStringAsFixed(0) : '');
      _stockCtrl = TextEditingController(
          text: _editingProduct != null ? _editingProduct!.stock.toString() : '');

      _selectedCatId = _editingProduct?.categoryId ??
          (categories.isNotEmpty ? categories.first.id : null);
      _selectedUnit = _editingProduct?.unit ?? 'pcs';
      _existingImagePath = _editingProduct?.imagePath;

      _isInit = true;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _skuCtrl.dispose();
    _hppCtrl.dispose();
    _priceCtrl.dispose();
    _stockCtrl.dispose();
    super.dispose();
  }

  final List<String> _units = const [
    'pcs',
    'kg',
    'gr',
    'liter',
    'ml',
    'box',
    'pack',
    'sachet',
  ];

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
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library, color: AppColors.primary),
                title: const Text('Galeri Foto'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickImage(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt, color: AppColors.primary),
                title: const Text('Kamera'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickImage(ImageSource.camera);
                },
              ),
              if (_selectedImageFile != null || (_existingImagePath != null && _existingImagePath!.isNotEmpty))
                ListTile(
                  leading: const Icon(Icons.delete_outline, color: AppColors.error),
                  title: const Text('Hapus Gambar', style: TextStyle(color: AppColors.error)),
                  onTap: () {
                    Navigator.pop(ctx);
                    setState(() {
                      _selectedImageFile = null;
                      _existingImagePath = null;
                    });
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments as ProductFormArgs?;
    final categories = args?.categories ?? [];
    final bool isEdit = _editingProduct != null;

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: Text(isEdit ? 'Ubah Produk' : 'Tambah Produk Baru'),
        elevation: 0,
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
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Section 0: Foto Produk
              _buildSectionHeader(
                title: 'Foto Produk',
                icon: Icons.image_outlined,
              ),
              Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: Colors.grey.shade200),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Center(
                    child: Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        GestureDetector(
                          onTap: _isUploading ? null : _showImageSourceDialog,
                          child: Container(
                            width: 120,
                            height: 120,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.grey.shade300, width: 1.5),
                            ),
                            child: _selectedImageFile != null
                                ? ClipRRect(
                                    borderRadius: BorderRadius.circular(15),
                                    child: Image.file(_selectedImageFile!, fit: BoxFit.cover),
                                  )
                                : (_existingImagePath != null && _existingImagePath!.isNotEmpty)
                                    ? ClipRRect(
                                        borderRadius: BorderRadius.circular(15),
                                        child: Image.network(
                                          '${Env.baseUrlImage}$_existingImagePath',
                                          fit: BoxFit.cover,
                                          errorBuilder: (context, error, stackTrace) => const Icon(
                                            Icons.broken_image_outlined,
                                            size: 40,
                                            color: Colors.grey,
                                          ),
                                        ),
                                      )
                                    : Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(Icons.add_a_photo_outlined, size: 36, color: AppColors.primary.withOpacity(0.7)),
                                          const SizedBox(height: 6),
                                          const Text(
                                            'Pilih Foto',
                                            style: TextStyle(fontSize: 12, color: AppColors.textLight, fontWeight: FontWeight.w500),
                                          ),
                                        ],
                                      ),
                          ),
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: InkWell(
                            onTap: _isUploading ? null : _showImageSourceDialog,
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 2),
                              ),
                              child: const Icon(Icons.edit, size: 14, color: Colors.white),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Section 1: Informasional Produk
              _buildSectionHeader(
                title: 'Informasi Produk',
                icon: Icons.inventory_2_outlined,
              ),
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
                      TextFormField(
                        controller: _nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Nama Produk *',
                          hintText: 'Contoh: Kopi Susu Aren, Beras 5kg',
                          prefixIcon: Icon(Icons.label_outlined),
                        ),
                        validator: (value) =>
                            value == null || value.trim().isEmpty ? 'Nama produk wajib diisi' : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _skuCtrl,
                        decoration: const InputDecoration(
                          labelText: 'SKU / Barcode (Opsional)',
                          hintText: 'Contoh: PRD-00123',
                          prefixIcon: Icon(Icons.qr_code_outlined),
                        ),
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<int>(
                        isExpanded: true,
                        initialValue: _selectedCatId,
                        decoration: const InputDecoration(
                          labelText: 'Kategori Produk',
                          prefixIcon: Icon(Icons.category_outlined),
                        ),
                        items: categories.map((cat) {
                          return DropdownMenuItem<int>(
                            value: cat.id,
                            child: Text(
                              cat.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }).toList(),
                        selectedItemBuilder: (BuildContext context) {
                          return categories.map((cat) {
                            return Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                cat.name,
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ),
                            );
                          }).toList();
                        },
                        onChanged: (val) {
                          setState(() {
                            _selectedCatId = val;
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Section 2: Harga Produk
              _buildSectionHeader(
                title: 'Harga & Modal',
                icon: Icons.payments_outlined,
              ),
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
                      TextFormField(
                        controller: _hppCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Harga Pokok / Modal (HPP) *',
                          prefixText: 'Rp ',
                          prefixIcon: Icon(Icons.attach_money),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) return 'Modal (HPP) wajib diisi';
                          if (double.tryParse(value) == null) return 'Masukkan angka yang valid';
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _priceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Harga Jual *',
                          prefixText: 'Rp ',
                          prefixIcon: Icon(Icons.sell_outlined),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) return 'Harga jual wajib diisi';
                          if (double.tryParse(value) == null) return 'Masukkan angka yang valid';
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Section 3: Inventaris & Stok
              _buildSectionHeader(
                title: 'Stok & Satuan',
                icon: Icons.warehouse_outlined,
              ),
              Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: Colors.grey.shade200),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 3,
                        child: TextFormField(
                          controller: _stockCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Jumlah Stok *',
                            prefixIcon: Icon(Icons.numbers_outlined),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) return 'Stok wajib diisi';
                            if (int.tryParse(value) == null) return 'Masukkan angka yang valid';
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: _selectedUnit,
                          decoration: const InputDecoration(
                            labelText: 'Satuan',
                          ),
                          items: _units.map((unit) {
                            return DropdownMenuItem<String>(
                              value: unit,
                              child: Text(unit),
                            );
                          }).toList(),
                          selectedItemBuilder: (BuildContext context) {
                            return _units.map((unit) {
                              return Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  unit,
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                ),
                              );
                            }).toList();
                          },
                          onChanged: (val) {
                            if (val != null) {
                              setState(() {
                                _selectedUnit = val;
                              });
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),

              // Action Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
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
                        ? 'Mengunggah Gambar...'
                        : (isEdit ? 'Simpan Perubahan' : 'Tambah Produk'),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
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
      padding: const EdgeInsets.only(left: 4.0, bottom: 8.0),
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
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isUploading = true;
      });

      String? imagePathToSave = _existingImagePath;

      if (_selectedImageFile != null) {
        final uploadedPath = await ProductsProvider.uploadImage(_selectedImageFile!);
        if (uploadedPath != null) {
          imagePathToSave = uploadedPath;
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Gagal mengunggah gambar. Silakan periksa koneksi backend.'),
                backgroundColor: AppColors.error,
              ),
            );
            setState(() {
              _isUploading = false;
            });
          }
          return;
        }
      }

      final prod = ProductModel(
        id: _editingProduct?.id,
        name: _nameCtrl.text.trim(),
        sku: _skuCtrl.text.trim().isEmpty ? null : _skuCtrl.text.trim(),
        hpp: double.parse(_hppCtrl.text),
        price: double.parse(_priceCtrl.text),
        stock: int.parse(_stockCtrl.text),
        categoryId: _selectedCatId,
        imagePath: imagePathToSave,
        unit: _selectedUnit,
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
          backgroundColor: AppColors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );

      Navigator.pop(context);
    }
  }
}
