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
import '../../env.dart';
import '../../services/products_provider.dart';
import '../../services/barcode_catalog_provider.dart';
import 'product_form_screen.dart';
import '../cashier/barcode_scanner_screen.dart';
import '../dashboard/app_drawer.dart';

class StockScreen extends StatefulWidget {
  const StockScreen({super.key});

  @override
  State<StockScreen> createState() => _StockScreenState();
}

class _StockScreenState extends State<StockScreen> {
  final TextEditingController _categoryNameController = TextEditingController();
  bool _barcodeBusy = false;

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

  Future<void> _showAddProductOptions(List<CategoryModel> categories) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Text(
                  'Tambah Barang',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.edit_note, color: AppColors.primary),
                title: const Text('Isi form manual'),
                subtitle: const Text('Ketik nama, harga, stok, dan kapasitas jual'),
                onTap: () => Navigator.pop(ctx, 'manual'),
              ),
              ListTile(
                leading: const Icon(Icons.qr_code_scanner, color: AppColors.primary),
                title: const Text('Scan barcode'),
                subtitle: const Text('Cari di stok; jika belum ada, lanjut isi form'),
                onTap: () => Navigator.pop(ctx, 'scan'),
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );

    if (!mounted || choice == null) return;

    if (choice == 'manual') {
      await Navigator.pushNamed(
        context,
        '/product-form',
        arguments: ProductFormArgs(categories: categories),
      );
      if (mounted) context.read<ProductCubit>().loadProducts();
      return;
    }

    if (choice == 'scan') {
      await _scanForAddProduct(categories);
    }
  }

  Future<void> _scanForAddProduct(List<CategoryModel> categories) async {
    if (_barcodeBusy) return;
    final code = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => const BarcodeScannerScreen(requireConfirmation: true),
      ),
    );
    if (!mounted || code == null || code.isEmpty) return;

    setState(() => _barcodeBusy = true);
    try {
      final result = await ProductsProvider.getByBarcode(code);
      if (!mounted) return;

      if (result != null) {
        final openEdit = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Barang sudah ada'),
            content: Text(
              '"${result.product.name}" sudah terdaftar '
              '(${result.sellUnit.name}).\n\nBuka form edit?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Tutup'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Edit Barang'),
              ),
            ],
          ),
        );
        if (openEdit == true && mounted) {
          await Navigator.pushNamed(
            context,
            '/product-form',
            arguments: ProductFormArgs(
              product: result.product,
              categories: categories,
            ),
          );
          if (mounted) context.read<ProductCubit>().loadProducts();
        }
        return;
      }

      // Lookup nama dari katalog publik sebelum buka form
      final catalog = await BarcodeCatalogProvider.lookup(code);
      if (!mounted) return;

      await Navigator.pushNamed(
        context,
        '/product-form',
        arguments: ProductFormArgs(
          categories: categories,
          prefilledBarcode: code,
          prefilledName: catalog?.suggestedName,
        ),
      );
      if (mounted) context.read<ProductCubit>().loadProducts();
    } finally {
      if (mounted) setState(() => _barcodeBusy = false);
    }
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
              icon:
                  const Icon(Icons.screen_rotation, color: AppColors.textDark),
              onPressed: () {
                final isPortrait =
                    MediaQuery.of(context).orientation == Orientation.portrait;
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
              Tab(
                  text: 'Daftar Barang',
                  icon: Icon(Icons.inventory_2_outlined)),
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
              onPressed: _barcodeBusy
                  ? null
                  : () {
                      final int currentTab =
                          DefaultTabController.of(context).index;
                      if (currentTab == 0) {
                        _showAddProductOptions(state.categories);
                      } else {
                        _showCategoryFormDialog(context);
                      }
                    },
              child: _barcodeBusy
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.add),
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
            leading: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: (product.imagePath != null && product.imagePath!.isNotEmpty)
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        '${Env.baseUrlImage}${product.imagePath}',
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => const Icon(
                          Icons.inventory_2_outlined,
                          color: AppColors.primary,
                          size: 22,
                        ),
                      ),
                    )
                  : const Icon(
                      Icons.inventory_2_outlined,
                      color: AppColors.primary,
                      size: 22,
                    ),
            ),
            title: Text(
              product.name,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            subtitle: Text(
              'Kategori: $categoryName • Stok: ${product.stock} ${product.baseUnit}'
                  '${product.sellUnits.length > 1 ? ' • ${product.sellUnits.length} kapasitas' : ''}',
              style: TextStyle(
                color: product.isOutOfStock || product.isLowStock
                    ? AppColors.error
                    : AppColors.textLight,
                fontWeight: product.isOutOfStock || product.isLowStock
                    ? FontWeight.bold
                    : FontWeight.normal,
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
                    if (product.sku != null && product.sku!.isNotEmpty)
                      Expanded(
                        child: Text(
                          'SKU: ${product.sku}',
                          style: const TextStyle(
                              color: Colors.grey, fontSize: 12),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    if (product.sku != null && product.sku!.isNotEmpty)
                      const SizedBox(width: 8),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.edit, size: 16),
                      label: const Text('Edit'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        foregroundColor: AppColors.primary,
                      ),
                      onPressed: () {
                        Navigator.pushNamed(
                          context,
                          '/product-form',
                          arguments: ProductFormArgs(
                            product: product,
                            categories: state.categories,
                          ),
                        );
                      },
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.delete, size: 16),
                      label: const Text('Hapus'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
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
        child:
            Text('Belum ada kategori.', style: TextStyle(color: Colors.grey)),
      );
    }

    return ListView.separated(
      itemCount: state.categories.length,
      padding: const EdgeInsets.all(16),
      separatorBuilder: (context, index) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final cat = state.categories[index];
        final prodCount =
            state.products.where((p) => p.categoryId == cat.id).length;

        return ListTile(
          title: Text(cat.name,
              style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text('$prodCount produk • ketuk untuk atur produk'),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.chevron_right, color: Colors.grey),
              IconButton(
                icon: const Icon(Icons.delete_outline, color: AppColors.error),
                onPressed: () {
                  _showDeleteCategoryConfirmDialog(context, cat, prodCount);
                },
              ),
            ],
          ),
          onTap: () => _showCategoryProductsEditor(context, state, cat),
        );
      },
    );
  }

  Future<void> _showCategoryProductsEditor(
    BuildContext context,
    ProductLoaded state,
    CategoryModel cat,
  ) async {
    final selected = state.products
        .where((p) => p.categoryId == cat.id && p.id != null)
        .map((p) => p.id!)
        .toSet();

    final result = await showModalBottomSheet<Set<int>>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return _CategoryProductsPicker(
          categoryName: cat.name,
          products: state.products,
          initiallySelected: selected,
        );
      },
    );

    if (result != null && mounted && cat.id != null) {
      await context.read<ProductCubit>().setCategoryProducts(cat.id!, result);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Produk kategori "${cat.name}" disimpan')),
        );
      }
    }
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
                  context
                      .read<ProductCubit>()
                      .addCategory(CategoryModel(name: name));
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
          content: Text(
              'Apakah Anda yakin ingin menghapus "${product.name}" dari sistem?'),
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

  void _showDeleteCategoryConfirmDialog(
      BuildContext context, CategoryModel cat, int prodCount) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          title: const Text('Hapus Kategori'),
          content: Text(
            'Apakah Anda yakin ingin menghapus kategori "${cat.name}"?\n'
            'Terdapat $prodCount produk dalam kategori ini. Produk tersebut akan menjadi tanpa kategori (tidak tampil di kasir).',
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

class _CategoryProductsPicker extends StatefulWidget {
  final String categoryName;
  final List<ProductModel> products;
  final Set<int> initiallySelected;

  const _CategoryProductsPicker({
    required this.categoryName,
    required this.products,
    required this.initiallySelected,
  });

  @override
  State<_CategoryProductsPicker> createState() =>
      _CategoryProductsPickerState();
}

class _CategoryProductsPickerState extends State<_CategoryProductsPicker> {
  late Set<int> _selected;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _selected = {...widget.initiallySelected};
  }

  @override
  Widget build(BuildContext context) {
    final filtered = widget.products.where((p) {
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase();
      return p.name.toLowerCase().contains(q) ||
          (p.sku?.toLowerCase().contains(q) ?? false);
    }).toList();

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      minChildSize: 0.45,
      maxChildSize: 0.95,
      builder: (_, scrollController) {
        return Column(
          children: [
            const SizedBox(height: 8),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Produk: ${widget.categoryName}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Batal'),
                  ),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context, _selected),
                    child: const Text('Simpan'),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'Cari produk...',
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  isDense: true,
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '${_selected.length} dipilih • produk tanpa centang = tanpa kategori',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
              ),
            ),
            const Divider(height: 16),
            Expanded(
              child: ListView.builder(
                controller: scrollController,
                itemCount: filtered.length,
                itemBuilder: (_, index) {
                  final product = filtered[index];
                  final id = product.id;
                  if (id == null) return const SizedBox.shrink();
                  final checked = _selected.contains(id);
                  final otherCat = product.categoryId != null &&
                      !widget.initiallySelected.contains(id) &&
                      product.categoryId != null &&
                      !checked;
                  return CheckboxListTile(
                    value: checked,
                    title: Text(product.name),
                    subtitle: Text(
                      product.categoryId == null
                          ? 'Tanpa kategori'
                          : otherCat && !checked
                              ? 'Sudah di kategori lain'
                              : 'Stok: ${product.stock} ${product.baseUnit}',
                    ),
                    onChanged: (val) {
                      setState(() {
                        if (val == true) {
                          _selected.add(id);
                        } else {
                          _selected.remove(id);
                        }
                      });
                    },
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}
