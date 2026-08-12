import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../utilities/themes.dart';
import '../../utilities/currency_format.dart';
import '../../models/category_model.dart';
import '../../models/product_model.dart';
import '../../cubit/product/product_cubit.dart';
import '../../cubit/product/product_state.dart';
import '../../cubit/dashboard/dashboard_cubit.dart';
import '../dashboard/app_drawer.dart';

class StockScreen extends StatefulWidget {
  const StockScreen({super.key});

  @override
  State<StockScreen> createState() => _StockScreenState();
}

class _StockScreenState extends State<StockScreen> {
  final TextEditingController _categoryNameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    context.read<ProductCubit>().loadProducts();
  }

  @override
  void dispose() {
    _categoryNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        drawer: const AppDrawer(currentRoute: '/stock'),
        appBar: AppBar(
          title: const Text('Manajemen Barang & Stok'),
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
            indicatorColor: AppColors.primary,
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textLight,
            tabs: [
              Tab(text: 'Daftar Barang', icon: Icon(Icons.inventory_2_outlined)),
              Tab(text: 'Kategori', icon: Icon(Icons.category_outlined)),
            ],
          ),
        ),
        body: BlocBuilder<ProductCubit, ProductState>(
          builder: (context, state) {
            if (state is ProductLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            if (state is ProductError) {
              return Center(child: Text(state.message));
            }

            if (state is ProductLoaded) {
              return TabBarView(
                children: [
                  _buildProductsTab(state),
                  _buildCategoriesTab(state),
                ],
              );
            }

            return const SizedBox.shrink();
          },
        ),
        floatingActionButton: BlocBuilder<ProductCubit, ProductState>(
          builder: (context, state) {
            if (state is! ProductLoaded) return const SizedBox.shrink();
            return FloatingActionButton(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              onPressed: () {
                final int currentTab = DefaultTabController.of(context).index;
                if (currentTab == 0) {
                  _showProductFormDialog(context, state.categories);
                } else {
                  _showCategoryFormDialog(context);
                }
              },
              child: const Icon(Icons.add),
            );
          },
        ),
      ),
    );
  }

  Widget _buildProductsTab(ProductLoaded state) {
    if (state.products.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inventory_outlined, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'Belum ada produk terdaftar.',
              style: TextStyle(color: Colors.grey, fontSize: 16),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: state.products.length,
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemBuilder: (context, index) {
        final product = state.products[index];
        final categoryName = state.categories
            .firstWhere((c) => c.id == product.categoryId,
                orElse: () => CategoryModel(name: 'Lain-lain'))
            .name;

        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: Colors.grey.shade200),
          ),
          child: ExpansionTile(
            title: Text(
              product.name,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            subtitle: Text(
              'Kategori: $categoryName • Stok: ${product.stock} ${product.unit}',
              style: TextStyle(
                color: product.stock <= 5 ? AppColors.error : AppColors.textLight,
                fontWeight: product.stock <= 5 ? FontWeight.bold : FontWeight.normal,
              ),
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  CurrencyFormatter.format(product.price),
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    color: AppColors.primary,
                    fontSize: 14,
                  ),
                ),
                Text(
                  'Modal: ${CurrencyFormatter.format(product.hpp)}',
                  style: const TextStyle(fontSize: 10, color: Colors.grey),
                ),
              ],
            ),
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (product.sku != null && product.sku!.isNotEmpty) ...[
                      Text(
                        'SKU: ${product.sku}',
                        style: const TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                      const Spacer(),
                    ],
                    OutlinedButton.icon(
                      icon: const Icon(Icons.edit, size: 16),
                      label: const Text('Edit'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        foregroundColor: AppColors.primary,
                      ),
                      onPressed: () {
                        _showProductFormDialog(context, state.categories, product: product);
                      },
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.delete, size: 16),
                      label: const Text('Hapus'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        foregroundColor: AppColors.error,
                        side: const BorderSide(color: AppColors.error),
                      ),
                      onPressed: () {
                        _showDeleteConfirmDialog(context, product);
                      },
                    ),
                  ],
                ),
              )
            ],
          ),
        );
      },
    );
  }

  Widget _buildCategoriesTab(ProductLoaded state) {
    if (state.categories.isEmpty) {
      return const Center(
        child: Text('Belum ada kategori.', style: TextStyle(color: Colors.grey)),
      );
    }

    return ListView.separated(
      itemCount: state.categories.length,
      padding: const EdgeInsets.all(16),
      separatorBuilder: (context, index) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final cat = state.categories[index];
        final prodCount = state.products.where((p) => p.categoryId == cat.id).length;

        return ListTile(
          title: Text(cat.name, style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text('$prodCount produk terdaftar'),
          trailing: IconButton(
            icon: const Icon(Icons.delete_outline, color: AppColors.error),
            onPressed: () {
              _showDeleteCategoryConfirmDialog(context, cat, prodCount);
            },
          ),
        );
      },
    );
  }

  void _showProductFormDialog(
    BuildContext context,
    List<CategoryModel> categories, {
    ProductModel? product,
  }) {
    final bool isEdit = product != null;
    final formKey = GlobalKey<FormState>();

    final TextEditingController nameCtrl = TextEditingController(text: product?.name ?? '');
    final TextEditingController skuCtrl = TextEditingController(text: product?.sku ?? '');
    final TextEditingController hppCtrl = TextEditingController(text: product?.hpp.toStringAsFixed(0) ?? '');
    final TextEditingController priceCtrl = TextEditingController(text: product?.price.toStringAsFixed(0) ?? '');
    final TextEditingController stockCtrl = TextEditingController(text: product?.stock.toString() ?? '');
    int? selectedCatId = product?.categoryId ?? (categories.isNotEmpty ? categories.first.id : null);
    String selectedUnit = product?.unit ?? 'pcs';

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              title: Text(isEdit ? 'Ubah Produk' : 'Tambah Produk Baru'),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: nameCtrl,
                        decoration: const InputDecoration(labelText: 'Nama Produk *'),
                        validator: (value) => value == null || value.trim().isEmpty ? 'Nama harus diisi' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: skuCtrl,
                        decoration: const InputDecoration(labelText: 'SKU / Barcode (Opsional)'),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: hppCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(labelText: 'Harga Pokok (HPP) *', prefixText: 'Rp '),
                              validator: (value) {
                                if (value == null || value.isEmpty) return 'Harus diisi';
                                if (double.tryParse(value) == null) return 'Angka tidak valid';
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: priceCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(labelText: 'Harga Jual *', prefixText: 'Rp '),
                              validator: (value) {
                                if (value == null || value.isEmpty) return 'Harus diisi';
                                if (double.tryParse(value) == null) return 'Angka tidak valid';
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 3,
                            child: TextFormField(
                              controller: stockCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(labelText: 'Stok *'),
                              validator: (value) {
                                if (value == null || value.isEmpty) return 'Harus diisi';
                                if (int.tryParse(value) == null) return 'Angka tidak valid';
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: DropdownButtonFormField<String>(
                              isExpanded: true,
                              value: selectedUnit,
                              decoration: const InputDecoration(labelText: 'Satuan'),
                              items: const [
                                DropdownMenuItem(value: 'pcs', child: Text('pcs')),
                                DropdownMenuItem(value: 'kg', child: Text('kg')),
                                DropdownMenuItem(value: 'gr', child: Text('gr')),
                                DropdownMenuItem(value: 'liter', child: Text('liter')),
                                DropdownMenuItem(value: 'ml', child: Text('ml')),
                                DropdownMenuItem(value: 'box', child: Text('box')),
                                DropdownMenuItem(value: 'pack', child: Text('pack')),
                                DropdownMenuItem(value: 'sachet', child: Text('sachet')),
                              ],
                              onChanged: (val) {
                                setState(() {
                                  selectedUnit = val ?? 'pcs';
                                });
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        value: selectedCatId,
                        decoration: const InputDecoration(labelText: 'Kategori'),
                        items: categories.map((cat) {
                          return DropdownMenuItem<int>(
                            value: cat.id,
                            child: Text(cat.name),
                          );
                        }).toList(),
                        onChanged: (val) {
                          setState(() {
                            selectedCatId = val;
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  onPressed: () {
                    if (formKey.currentState!.validate()) {
                      final prod = ProductModel(
                        id: product?.id,
                        name: nameCtrl.text.trim(),
                        sku: skuCtrl.text.trim().isEmpty ? null : skuCtrl.text.trim(),
                        hpp: double.parse(hppCtrl.text),
                        price: double.parse(priceCtrl.text),
                        stock: int.parse(stockCtrl.text),
                        categoryId: selectedCatId,
                        imagePath: product?.imagePath,
                        unit: selectedUnit,
                      );

                      if (isEdit) {
                        context.read<ProductCubit>().editProduct(prod);
                      } else {
                        context.read<ProductCubit>().addProduct(prod);
                      }

                      // Refresh dashboard stats
                      context.read<DashboardCubit>().loadDashboard();

                      Navigator.pop(context);
                    }
                  },
                  child: const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showCategoryFormDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          title: const Text('Tambah Kategori Baru'),
          content: TextField(
            controller: _categoryNameController,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Nama Kategori',
              hintText: 'Sembako, Minuman, Snack...',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                _categoryNameController.clear();
                Navigator.pop(context);
              },
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                final name = _categoryNameController.text.trim();
                if (name.isNotEmpty) {
                  context.read<ProductCubit>().addCategory(CategoryModel(name: name));
                  _categoryNameController.clear();
                  Navigator.pop(context);
                }
              },
              child: const Text('Tambah'),
            ),
          ],
        );
      },
    );
  }

  void _showDeleteConfirmDialog(BuildContext context, ProductModel product) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          title: const Text('Hapus Produk'),
          content: Text('Apakah Anda yakin ingin menghapus "${product.name}" dari sistem?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
              onPressed: () {
                context.read<ProductCubit>().removeProduct(product.id!);
                context.read<DashboardCubit>().loadDashboard();
                Navigator.pop(context);
              },
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );
  }

  void _showDeleteCategoryConfirmDialog(BuildContext context, CategoryModel cat, int prodCount) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          title: const Text('Hapus Kategori'),
          content: Text(
            'Apakah Anda yakin ingin menghapus kategori "${cat.name}"?\n'
            'Terdapat $prodCount produk dalam kategori ini. Produk tersebut akan dipindahkan ke kategori "Lain-lain".',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
              onPressed: () {
                context.read<ProductCubit>().removeCategory(cat.id!);
                Navigator.pop(context);
              },
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );
  }
}
