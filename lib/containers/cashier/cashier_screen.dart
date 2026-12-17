import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../utilities/themes.dart';
import '../../utilities/currency_format.dart';
import '../../models/product_model.dart';
import '../../models/product_sell_unit_model.dart';
import '../../models/category_model.dart';
import '../../cubit/product/product_cubit.dart';
import '../../cubit/product/product_state.dart';
import '../../cubit/cashier/cashier_cubit.dart';
import '../../cubit/cashier/cashier_state.dart';
import '../../cubit/dashboard/dashboard_cubit.dart';
import '../dashboard/app_drawer.dart';
import '../../cubit/settings/settings_cubit.dart';
import '../../cubit/settings/settings_state.dart';
import '../../cubit/pending/pending_cubit.dart';
import '../../cubit/pending/pending_state.dart';
import '../../models/transaction_detail_model.dart';
import '../../services/transactions_provider.dart';
import '../../services/products_provider.dart';
import '../../services/barcode_catalog_provider.dart';
import '../../env.dart';
import '../stock/product_form_screen.dart';
import 'barcode_scanner_screen.dart';

class CashierScreen extends StatefulWidget {
  const CashierScreen({super.key});

  @override
  State<CashierScreen> createState() => _CashierScreenState();
}

class _CashierScreenState extends State<CashierScreen> {
  String _searchQuery = '';
  int? _selectedCategoryId;
  bool _showCategoriesFirst = true;
  String _hidBuffer = '';
  DateTime? _hidLastKeyAt;
  bool _barcodeBusy = false;

  @override
  void initState() {
    super.initState();
    context.read<ProductCubit>().loadProducts();
    context.read<PendingCubit>().loadPendingTransactions();
    HardwareKeyboard.instance.addHandler(_onHardwareKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onHardwareKey);
    super.dispose();
  }

  bool _onHardwareKey(KeyEvent event) {
    if (event is! KeyDownEvent) return false;

    // Skip when typing into a text field (manual search)
    final primary = FocusManager.instance.primaryFocus;
    if (primary != null && primary.context != null) {
      final widget = primary.context!.widget;
      if (widget.runtimeType.toString().contains('EditableText')) {
        _hidBuffer = '';
        return false;
      }
    }

    final now = DateTime.now();
    if (_hidLastKeyAt != null &&
        now.difference(_hidLastKeyAt!) > const Duration(milliseconds: 80)) {
      _hidBuffer = '';
    }
    _hidLastKeyAt = now;

    if (event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter) {
      final code = _hidBuffer.trim();
      _hidBuffer = '';
      if (code.length >= 4) {
        _handleBarcode(code);
        return true;
      }
      return false;
    }

    final char = event.character;
    if (char != null && char.isNotEmpty && char != '\n' && char != '\r') {
      _hidBuffer += char;
    }
    return false;
  }

  Future<void> _openCameraScanner() async {
    final code = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => const BarcodeScannerScreen(requireConfirmation: false),
      ),
    );
    if (code != null && code.isNotEmpty) {
      await _handleBarcode(code);
    }
  }

  Future<void> _handleBarcode(String barcode) async {
    if (_barcodeBusy) return;
    setState(() => _barcodeBusy = true);
    try {
      final result = await ProductsProvider.getByBarcode(barcode);
      if (!mounted) return;

      if (result != null) {
        if (result.product.categoryId == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '"${result.product.name}" belum punya kategori. Atur di Stok → Kategori.',
              ),
              backgroundColor: Colors.orange,
            ),
          );
          return;
        }
        context.read<CashierCubit>().addToCart(
              result.product,
              sellUnit: result.sellUnit,
            );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Ditambah: ${result.product.name} (${result.sellUnit.name})',
            ),
            duration: const Duration(milliseconds: 900),
          ),
        );
        return;
      }

      final create = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('SKU belum terdaftar'),
          content: Text('Barcode "$barcode" tidak ditemukan. Tambah produk baru?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Tambah Produk'),
            ),
          ],
        ),
      );

      if (create == true && mounted) {
        final prodState = context.read<ProductCubit>().state;
        final categories =
            prodState is ProductLoaded ? prodState.categories : <CategoryModel>[];
        final catalog = await BarcodeCatalogProvider.lookup(barcode);
        if (!mounted) return;
        await Navigator.pushNamed(
          context,
          '/product-form',
          arguments: ProductFormArgs(
            categories: categories,
            prefilledBarcode: barcode,
            prefilledName: catalog?.suggestedName,
          ),
        );
        if (mounted) {
          context.read<ProductCubit>().loadProducts();
        }
      }
    } finally {
      if (mounted) setState(() => _barcodeBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CashierCubit, CashierState>(
      builder: (context, cashierState) {
        final bool isLandscape = MediaQuery.of(context).orientation == Orientation.landscape;

        return Scaffold(
          drawer: const AppDrawer(currentRoute: '/cashier'),
          appBar: AppBar(
            title: const Text('Kasir posTWINS'),
            actions: [
              BlocBuilder<PendingCubit, PendingState>(
                builder: (context, pendingState) {
                  return Stack(
                    alignment: Alignment.center,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.pause_circle_outline, color: AppColors.textDark),
                        tooltip: 'Daftar Pending',
                        onPressed: () {
                          _showPendingListModal(context);
                        },
                      ),
                      if (pendingState.count > 0)
                        Positioned(
                          right: 6,
                          top: 6,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: Colors.orange,
                              shape: BoxShape.circle,
                            ),
                            constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                            child: Text(
                              '${pendingState.count}',
                              style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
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
          body: BlocListener<CashierCubit, CashierState>(
            listener: (context, state) {
              if (state.status == CashierStatus.success) {
                // Transaction success popup
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Transaksi Berhasil Disimpan!'),
                    backgroundColor: AppColors.green,
                  ),
                );
                // Refresh systems
                context.read<ProductCubit>().loadProducts();
                context.read<DashboardCubit>().loadDashboard();
                context.read<PendingCubit>().loadPendingTransactions();
                context.read<CashierCubit>().clearCart();
              } else if (state.status == CashierStatus.error) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(state.errorMessage ?? 'Gagal memproses transaksi'),
                    backgroundColor: AppColors.error,
                  ),
                );
              }
            },
            child: BlocBuilder<ProductCubit, ProductState>(
              builder: (context, prodState) {
                if (prodState is ProductLoading) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (prodState is ProductLoaded) {
                  // Produk tanpa kategori tidak ditampilkan di kasir
                  final catalogProducts = prodState.products
                      .where((p) => p.categoryId != null)
                      .toList();
                  final filteredProducts = catalogProducts.where((p) {
                    final matchSearch = p.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                        (p.sku?.toLowerCase().contains(_searchQuery.toLowerCase()) ?? false);
                    final matchCat = _selectedCategoryId == null || p.categoryId == _selectedCategoryId;
                    return matchSearch && matchCat;
                  }).toList();

                  if (isLandscape) {
                    // Side-by-side view in landscape mode
                    return Row(
                      children: [
                        Expanded(
                          flex: 5,
                          child: _buildProductsPanel(prodState, filteredProducts),
                        ),
                        const VerticalDivider(width: 1),
                        const Expanded(
                          flex: 4,
                          child: CartPanel(),
                        ),
                      ],
                    );
                  } else {
                    // Product only view in portrait mode
                    return _buildProductsPanel(prodState, filteredProducts);
                  }
                }

                return const Center(child: Text('Gagal memuat katalog produk.'));
              },
            ),
          ),
          floatingActionButton: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (!isLandscape && cashierState.cartItems.isNotEmpty) ...[
                FloatingActionButton.extended(
                  heroTag: 'cashier_cart_fab',
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => MultiBlocProvider(
                          providers: [
                            BlocProvider.value(value: context.read<CashierCubit>()),
                            BlocProvider.value(value: context.read<ProductCubit>()),
                          ],
                          child: const CartScreen(),
                        ),
                      ),
                    );
                  },
                  backgroundColor: AppColors.primary,
                  icon: const Icon(Icons.shopping_cart, color: Colors.white),
                  label: Text(
                    'Keranjang (${cashierState.cartItems.fold(0, (sum, item) => sum + item.qty)})',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              FloatingActionButton(
                heroTag: 'cashier_scan_fab',
                onPressed: _barcodeBusy ? null : _openCameraScanner,
                backgroundColor: AppColors.accent,
                tooltip: 'Scan barcode',
                child: _barcodeBusy
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.qr_code_scanner, color: Colors.white),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildProductsPanel(ProductLoaded prodState, List<ProductModel> filteredProducts) {
    final categories = prodState.categories;

    return Padding(
      padding: const EdgeInsets.all(12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Search & Filter header
          Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Cari nama produk atau SKU...',
                    prefixIcon: const Icon(Icons.search, color: Colors.grey),
                    fillColor: Colors.white,
                    filled: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey.shade200),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey.shade200),
                    ),
                  ),
                  onChanged: (val) {
                    setState(() {
                      _searchQuery = val;
                    });
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // View Mode Selector
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment<bool>(
                value: true,
                label: Text('Kategori'),
                icon: Icon(Icons.category_outlined, size: 18),
              ),
              ButtonSegment<bool>(
                value: false,
                label: Text('Produk'),
                icon: Icon(Icons.list_alt, size: 18),
              ),
            ],
            selected: {_showCategoriesFirst},
            onSelectionChanged: (Set<bool> newSelection) {
              setState(() {
                _showCategoriesFirst = newSelection.first;
                _selectedCategoryId = null; // Reset category filter on toggle
              });
            },
            style: SegmentedButton.styleFrom(
              selectedBackgroundColor: AppColors.primary.withOpacity(0.15),
              selectedForegroundColor: AppColors.primary,
              textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              padding: const EdgeInsets.symmetric(vertical: 8),
            ),
          ),
          const SizedBox(height: 12),

          // Layout display based on selection
          Expanded(
            child: _showCategoriesFirst
                ? _buildCategoryFirstView(prodState, filteredProducts, categories)
                : _buildDirectProductView(prodState, filteredProducts),
          ),
        ],
      ),
    );
  }

  // View 1: Tampilan Produk Langsung
  Widget _buildDirectProductView(ProductLoaded prodState, List<ProductModel> filteredProducts) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Product List
        Expanded(
          child: filteredProducts.isEmpty
              ? const Center(
                  child: Text(
                    'Produk tidak ditemukan.',
                    style: TextStyle(color: Colors.grey),
                  ),
                )
              : ListView.builder(
                  itemCount: filteredProducts.length,
                  itemBuilder: (context, index) {
                    final product = filteredProducts[index];
                    final categoryName = prodState.categories
                        .firstWhere((c) => c.id == product.categoryId,
                            orElse: () => CategoryModel(name: 'Lain-lain'))
                        .name;

                    return _buildProductListItem(product, categoryName);
                  },
                ),
        ),
      ],
    );
  }

  // View 2: Tampilan Kategori Dulu
  Widget _buildCategoryFirstView(
    ProductLoaded prodState,
    List<ProductModel> filteredProducts,
    List<CategoryModel> categories,
  ) {
    // If user is searching, bypass category grid and show matching products directly (UX improvement)
    if (_searchQuery.isNotEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4.0),
            child: Text(
              'Hasil Pencarian untuk "$_searchQuery":',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: AppColors.textDark,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: filteredProducts.isEmpty
                ? const Center(
                    child: Text(
                      'Produk tidak ditemukan.',
                      style: TextStyle(color: Colors.grey),
                    ),
                  )
                : ListView.builder(
                    itemCount: filteredProducts.length,
                    itemBuilder: (context, index) {
                      final product = filteredProducts[index];
                      final categoryName = prodState.categories
                          .firstWhere((c) => c.id == product.categoryId,
                              orElse: () => CategoryModel(name: 'Lain-lain'))
                          .name;

                      return _buildProductListItem(product, categoryName);
                    },
                  ),
          ),
        ],
      );
    }

    // Otherwise, show categories or filtered products by category
    if (_selectedCategoryId == null) {
      // Show Category List
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 4.0),
            child: Text(
              'Pilih Kategori:',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: AppColors.textDark,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: categories.isEmpty
                ? const Center(
                    child: Text(
                      'Belum ada kategori. Atur di Stok → Kategori.',
                      style: TextStyle(color: Colors.grey),
                    ),
                  )
                : ListView.builder(
                    itemCount: categories.length,
                    itemBuilder: (context, index) {
                      final cat = categories[index];
                      final count = prodState.products
                          .where((p) => p.categoryId == cat.id)
                          .length;
                      return _buildCategoryListItem(cat, count);
                    },
                  ),
          ),
        ],
      );
    } else {
      // Show products in selected category
      final selectedCategoryName = prodState.categories
          .firstWhere((c) => c.id == _selectedCategoryId,
              orElse: () => CategoryModel(id: null, name: 'Lain-lain'))
          .name;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Breadcrumbs / Back button row
          Row(
            children: [
              IconButton(
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.primary.withOpacity(0.1),
                  foregroundColor: AppColors.primary,
                ),
                icon: const Icon(Icons.arrow_back, size: 18),
                onPressed: () {
                  setState(() {
                    _selectedCategoryId = null;
                  });
                },
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  selectedCategoryName,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              Text(
                '${filteredProducts.length} Produk',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textLight,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Product List inside category
          Expanded(
            child: filteredProducts.isEmpty
                ? const Center(
                    child: Text(
                      'Tidak ada produk di kategori ini.',
                      style: TextStyle(color: Colors.grey),
                    ),
                  )
                : ListView.builder(
                    itemCount: filteredProducts.length,
                    itemBuilder: (context, index) {
                      final product = filteredProducts[index];
                      final categoryName = prodState.categories
                          .firstWhere((c) => c.id == product.categoryId,
                              orElse: () => CategoryModel(name: 'Lain-lain'))
                          .name;

                      return _buildProductListItem(product, categoryName);
                    },
                  ),
          ),
        ],
      );
    }
  }

  Widget _buildCategoryListItem(CategoryModel category, int productCount) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 4),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: AppColors.primary.withOpacity(0.1),
          width: 1,
        ),
      ),
      child: InkWell(
        onTap: () {
          setState(() {
            _selectedCategoryId = category.id;
          });
        },
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.folder_open_outlined,
                  size: 20,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category.name,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$productCount Produk',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textLight,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios,
                size: 14,
                color: AppColors.textLight,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _onProductTap(ProductModel product) async {
    if (product.stock <= 0) return;
    final units = product.sellUnits.isNotEmpty
        ? product.sellUnits
        : [product.defaultSellUnit];

    if (units.length == 1) {
      context.read<CashierCubit>().addToCart(product, sellUnit: units.first);
      return;
    }

    final selected = await showModalBottomSheet<ProductSellUnitModel>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Text(
                  'Pilih kapasitas — ${product.name}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: units.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final u = units[i];
                    final avail = u.availableQty(product.stock);
                    return ListTile(
                      enabled: avail > 0,
                      title: Text(u.name),
                      subtitle: Text(
                        'Isi ${u.conversionToBase} ${product.baseUnit} • sisa $avail',
                      ),
                      trailing: Text(
                        CurrencyFormatter.format(u.price),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      onTap: avail > 0 ? () => Navigator.pop(ctx, u) : null,
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );

    if (selected != null && mounted) {
      context.read<CashierCubit>().addToCart(product, sellUnit: selected);
    }
  }

  Widget _buildProductListItem(ProductModel product, String categoryName) {
    final bool isOutOfStock = product.stock <= 0;
    final displayPrice = product.defaultSellUnit.price;

    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 4),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isOutOfStock ? Colors.grey.shade200 : AppColors.primary.withOpacity(0.1),
          width: 1,
        ),
      ),
      child: InkWell(
        onTap: isOutOfStock ? null : () => _onProductTap(product),
        child: Opacity(
          opacity: isOutOfStock ? 0.6 : 1.0,
          child: Padding(
            padding: const EdgeInsets.all(10.0),
            child: Row(
              children: [
                // Product Icon
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: (product.imagePath != null && product.imagePath!.isNotEmpty)
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            '${Env.baseUrlImage}${product.imagePath}',
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => Center(
                              child: Icon(
                                Icons.fastfood,
                                size: 26,
                                color: AppColors.primary.withOpacity(0.4),
                              ),
                            ),
                          ),
                        )
                      : Center(
                          child: Icon(
                            Icons.fastfood,
                            size: 26,
                            color: AppColors.primary.withOpacity(0.4),
                          ),
                        ),
                ),
                const SizedBox(width: 12),

                // Product details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        categoryName.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 8,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textLight,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        product.name,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textDark,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),

                      // Stock label
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: isOutOfStock
                              ? AppColors.error.withOpacity(0.1)
                              : product.isLowStock
                                  ? AppColors.yellow.withOpacity(0.1)
                                  : Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          isOutOfStock ? 'Habis' : 'Stok: ${product.stock}',
                          style: TextStyle(
                            fontSize: 8,
                            fontWeight: FontWeight.bold,
                            color: isOutOfStock
                                ? AppColors.error
                                : product.isLowStock
                                    ? AppColors.yellow
                                    : Colors.grey.shade700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),

                // Product price and add button
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      CurrencyFormatter.format(displayPrice),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (!isOutOfStock)
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Icon(
                          Icons.add,
                          size: 14,
                          color: Colors.white,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

}

void _showClearCartDialog(BuildContext context) {
  showDialog(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: const Text('Kosongkan Keranjang?'),
        content: const Text('Apakah Anda yakin ingin menghapus semua produk dari keranjang belanja?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              context.read<CashierCubit>().clearCart();
              Navigator.pop(dialogContext);
            },
            child: const Text('Kosongkan', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      );
    },
  );
}

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<CashierCubit, CashierState>(
      listener: (context, state) {
        if (state.status == CashierStatus.success) {
          Navigator.of(context).pop(); // Go back to cashier product page
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Keranjang Belanja'),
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
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined, color: AppColors.error),
              onPressed: () {
                _showClearCartDialog(context);
              },
              tooltip: 'Kosongkan Keranjang',
            ),
          ],
        ),
        body: const CartPanel(),
      ),
    );
  }
}

class CartPanel extends StatefulWidget {
  const CartPanel({super.key});

  @override
  State<CartPanel> createState() => _CartPanelState();
}

class _CartPanelState extends State<CartPanel> {
  final TextEditingController _discountController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final currentDiscount = context.read<CashierCubit>().state.discount;
    if (currentDiscount > 0) {
      _discountController.text = currentDiscount.toStringAsFixed(0);
    }
  }

  @override
  void dispose() {
    _discountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<CashierCubit, CashierState>(
      listenWhen: (previous, current) => previous.discount != current.discount,
      listener: (context, state) {
        if (state.discount == 0) {
          _discountController.clear();
        } else {
          _discountController.text = state.discount.toStringAsFixed(0);
        }
      },
      child: BlocBuilder<CashierCubit, CashierState>(
        builder: (context, state) {
          final settings = context.watch<SettingsCubit>().state;
          final isTaxEnabled = settings.isTaxEnabled;
          final taxRate = settings.taxRate;
          
          final double netAmount = state.subtotal - state.discount;
          final double taxAmount = isTaxEnabled ? (netAmount * (taxRate / 100)) : 0.0;
          final double finalTotal = (netAmount + taxAmount) < 0 ? 0.0 : (netAmount + taxAmount);

          if (state.cartItems.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.shopping_cart_outlined, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'Keranjang Belanja Kosong',
                    style: TextStyle(color: Colors.grey, fontSize: 16),
                  ),
                ],
              ),
            );
          }

          return Container(
            color: Colors.white,
            child: Column(
              children: [
                // Header row (only in landscape mode)
                if (MediaQuery.of(context).orientation == Orientation.landscape) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Keranjang Belanja',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textDark),
                        ),
                        TextButton.icon(
                          onPressed: () {
                            _showClearCartDialog(context);
                          },
                          icon: const Icon(Icons.delete_sweep_outlined, size: 18, color: AppColors.error),
                          label: const Text(
                            'Kosongkan',
                            style: TextStyle(color: AppColors.error, fontSize: 13, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                ],
                // Cart list
                Expanded(
                  child: ListView.separated(
                    itemCount: state.cartItems.length,
                    separatorBuilder: (context, index) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final item = state.cartItems[index];

                      // Fetch max stock of this item in selected sell unit
                      final prodState = context.read<ProductCubit>().state;
                      int maxStock = 999;
                      if (prodState is ProductLoaded) {
                        final prod = prodState.products.firstWhere(
                          (p) => p.id == item.productId,
                          orElse: () => prodState.products.first,
                        );
                        final conv = item.conversionToBase <= 0 ? 1.0 : item.conversionToBase;
                        maxStock = (prod.stock / conv).floor();
                      }

                      final unitLabel = item.sellUnitName != null && item.sellUnitName!.isNotEmpty
                          ? ' • ${item.sellUnitName}'
                          : '';

                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        title: Text(
                          item.productName,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          '${CurrencyFormatter.format(item.price)} x ${item.qty}$unitLabel',
                          style: const TextStyle(color: AppColors.textLight),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              CurrencyFormatter.format(item.total),
                              style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark),
                            ),
                            const SizedBox(width: 16),
                            Row(
                              children: [
                                IconButton(
                                  constraints: const BoxConstraints(),
                                  padding: EdgeInsets.zero,
                                  icon: const Icon(Icons.remove_circle_outline, color: AppColors.primary),
                                  onPressed: () {
                                    context.read<CashierCubit>().updateQuantity(
                                          item.productId,
                                          -1,
                                          maxStock,
                                          sellUnitId: item.sellUnitId,
                                        );
                                  },
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 12),
                                  child: Text(
                                    '${item.qty}',
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                ),
                                IconButton(
                                  constraints: const BoxConstraints(),
                                  padding: EdgeInsets.zero,
                                  icon: const Icon(Icons.add_circle_outline, color: AppColors.primary),
                                  onPressed: () {
                                    context.read<CashierCubit>().updateQuantity(
                                          item.productId,
                                          1,
                                          maxStock,
                                          sellUnitId: item.sellUnitId,
                                        );
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),

                // Totals & checkout panel
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        offset: const Offset(0, -4),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      // Subtotal
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Subtotal', style: TextStyle(color: AppColors.textLight)),
                          Text(
                            CurrencyFormatter.format(state.subtotal),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // Discount Form
                      Row(
                        children: [
                          const Text('Diskon (Rp)', style: TextStyle(color: AppColors.textLight)),
                          const Spacer(),
                          SizedBox(
                            width: 120,
                            height: 35,
                            child: TextField(
                              controller: _discountController,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                                hintText: '0',
                                fillColor: Colors.grey.shade100,
                                filled: true,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                              onChanged: (val) {
                                final double disc = double.tryParse(val) ?? 0.0;
                                context.read<CashierCubit>().applyDiscount(disc);
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (isTaxEnabled) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('PPN (${taxRate.toStringAsFixed(0)}%)', style: const TextStyle(color: AppColors.textLight)),
                            Text(
                              CurrencyFormatter.format(taxAmount),
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                      ],
                      const Divider(),
                      const SizedBox(height: 8),

                      // Total
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'TOTAL AKHIR',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          Text(
                            CurrencyFormatter.format(finalTotal),
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 20,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Hanya Simpan (pending) + Bayar — tanpa Batal agar tidak overflow
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _showHoldCartDialog(context),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.orange.shade800,
                                side: BorderSide(color: Colors.orange.shade400),
                                minimumSize: const Size(0, 48),
                                padding: const EdgeInsets.symmetric(horizontal: 10),
                              ),
                              icon: const Icon(Icons.pause_circle_outline, size: 20),
                              label: const Text(
                                'Simpan',
                                maxLines: 1,
                                softWrap: false,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: ElevatedButton(
                              onPressed: () {
                                Navigator.pushNamed(context, '/checkout');
                              },
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size(0, 48),
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                              ),
                              child: const Text(
                                'Bayar',
                                style: TextStyle(fontWeight: FontWeight.bold),
                                maxLines: 1,
                                softWrap: false,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

void _showHoldCartDialog(BuildContext context) {
  showDialog(
    context: context,
    builder: (dialogContext) => _HoldCartDialog(parentContext: context),
  );
}

class _HoldCartDialog extends StatefulWidget {
  final BuildContext parentContext;

  const _HoldCartDialog({required this.parentContext});

  @override
  State<_HoldCartDialog> createState() => _HoldCartDialogState();
}

class _HoldCartDialogState extends State<_HoldCartDialog> {
  late final TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    _noteController = TextEditingController();
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.pause_circle_outline, color: Colors.orange),
          SizedBox(width: 8),
          Text('Simpan Transaksi Pending'),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Simpan keranjang ini ke antrean pending untuk melayani pelanggan berikutnya.',
            style: TextStyle(fontSize: 13, color: AppColors.textLight),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _noteController,
            decoration: InputDecoration(
              labelText: 'Nama Pelanggan / Catatan (Opsional)',
              hintText: 'Contoh: Bpk. Budi / Meja 3',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.orange,
            foregroundColor: Colors.white,
          ),
          onPressed: () async {
            final parent = widget.parentContext;
            final cashierCubit = parent.read<CashierCubit>();
            final settings = parent.read<SettingsCubit>().state;
            final note = _noteController.text.trim();

            Navigator.pop(context);

            final success = await cashierCubit.holdCart(
              customerName: note.isEmpty ? null : note,
              taxRate: settings.taxRate,
              isTaxEnabled: settings.isTaxEnabled,
              rounding: settings.cashRoundingValue.toDouble(),
            );

            if (success && parent.mounted) {
              parent.read<PendingCubit>().loadPendingTransactions();
              ScaffoldMessenger.of(parent).showSnackBar(
                const SnackBar(
                  content: Text('Transaksi berhasil disimpan ke antrean pending!'),
                  backgroundColor: Colors.orange,
                ),
              );
            }
          },
          child: const Text('Simpan Pending', style: TextStyle(fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}

void _showPendingListModal(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (bottomContext) {
      return Container(
        height: MediaQuery.of(context).size.height * 0.75,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.pause_circle_filled, color: Colors.orange, size: 24),
                    SizedBox(width: 8),
                    Text(
                      'Daftar Transaksi Pending',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textDark),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(bottomContext),
                ),
              ],
            ),
            const Divider(),
            const SizedBox(height: 8),

            // Pending list
            Expanded(
              child: BlocBuilder<PendingCubit, PendingState>(
                builder: (context, state) {
                  if (state.isLoading) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (state.pendingTransactions.isEmpty) {
                    return const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.pause_circle_outline, size: 64, color: Colors.grey),
                          SizedBox(height: 12),
                          Text(
                            'Tidak ada transaksi pending.',
                            style: TextStyle(color: Colors.grey, fontSize: 16),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    itemCount: state.pendingTransactions.length,
                    itemBuilder: (context, index) {
                      final tx = state.pendingTransactions[index];
                      final details = state.detailsMap[tx.id] ?? [];
                      final String displayName = tx.customerName != null && tx.customerName!.isNotEmpty
                          ? tx.customerName!
                          : tx.invoiceNo;

                      final String dateFormatted = '${tx.createdAt.hour.toString().padLeft(2, '0')}:${tx.createdAt.minute.toString().padLeft(2, '0')} - ${tx.createdAt.day}/${tx.createdAt.month}/${tx.createdAt.year}';

                      return Card(
                        elevation: 2,
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: Colors.orange.shade200),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Title & Price Header
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      displayName,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.textDark,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    CurrencyFormatter.format(tx.total),
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w900,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${tx.invoiceNo} • $dateFormatted',
                                style: const TextStyle(fontSize: 12, color: AppColors.textLight),
                              ),
                              const SizedBox(height: 8),

                              // Items preview
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade50,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: details.map((d) => Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 2.0),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          '${d.qty}x ${d.productName}',
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                        Text(
                                          CurrencyFormatter.format(d.total),
                                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                                        ),
                                      ],
                                    ),
                                  )).toList(),
                                ),
                              ),
                              const SizedBox(height: 12),

                              // Action buttons
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  TextButton.icon(
                                    onPressed: () {
                                      _showCancelPendingDialog(context, tx.id!);
                                    },
                                    icon: const Icon(Icons.cancel_outlined, size: 16, color: AppColors.error),
                                    label: const Text('Batalkan', style: TextStyle(color: AppColors.error, fontSize: 12)),
                                  ),
                                  const SizedBox(width: 8),
                                  ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.primary,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    ),
                                    onPressed: () {
                                      final currentCart = context.read<CashierCubit>().state.cartItems;
                                      if (currentCart.isNotEmpty) {
                                        _showConfirmRestoreDialog(context, tx, details);
                                      } else {
                                        _restorePendingToCart(context, tx, details);
                                      }
                                    },
                                    icon: const Icon(Icons.download_done_rounded, size: 16),
                                    label: const Text('Ambil Transaksi', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      );
    },
  );
}

void _restorePendingToCart(BuildContext context, dynamic tx, List<TransactionDetailModel> details) async {
  List<TransactionDetailModel> itemsToRestore = details;
  if (itemsToRestore.isEmpty && tx.id != null) {
    itemsToRestore = await TransactionsProvider.getDetails(tx.id!);
  }

  if (context.mounted) {
    context.read<CashierCubit>().restoreCartFromDetails(itemsToRestore, tx.discount, pendingId: tx.id);
    Navigator.of(context).pop(); // Close bottom sheet
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Transaksi "${tx.customerName ?? tx.invoiceNo}" diambil. Silakan selesaikan pembayaran.'),
        backgroundColor: AppColors.primary,
      ),
    );
  }
}

void _showConfirmRestoreDialog(BuildContext context, dynamic tx, List<TransactionDetailModel> details) {
  showDialog(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: const Text('Ganti Keranjang Saat Ini?'),
        content: const Text('Keranjang kasir saat ini tidak kosong. Apakah Anda yakin ingin mengganti isi keranjang saat ini dengan transaksi pending?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(dialogContext);
              _restorePendingToCart(context, tx, details);
            },
            child: const Text('Ganti Keranjang', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      );
    },
  );
}

void _showCancelPendingDialog(BuildContext context, int pendingId) {
  showDialog(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: const Text('Batalkan Transaksi Pending?'),
        content: const Text('Apakah Anda yakin ingin membatalkan transaksi pending ini? Stok produk akan dikembalikan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              Navigator.pop(dialogContext);
              final success = await context.read<PendingCubit>().cancelPendingTransaction(pendingId);
              if (success && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Transaksi pending berhasil dibatalkan.'),
                    backgroundColor: AppColors.error,
                  ),
                );
              }
            },
            child: const Text('Ya, Batalkan', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      );
    },
  );
}
