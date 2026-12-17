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
import 'product_form_screen.dart';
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
              onPressed: () {
                final int currentTab = DefaultTabController.of(context).index;
                if (currentTab == 0) {
                  Navigator.pushNamed(
                    context,
                    '/product-form',
                    arguments: ProductFormArgs(categories: state.categories),
                  );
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
                color:
                    product.stock <= 5 ? AppColors.error : AppColors.textLight,
                fontWeight:
                    product.stock <= 5 ? FontWeight.bold : FontWeight.normal,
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
                        style:
                            const TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                      const Spacer(),
                    ],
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
