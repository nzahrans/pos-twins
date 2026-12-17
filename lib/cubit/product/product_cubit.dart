import 'package:flutter_bloc/flutter_bloc.dart';
import '../../services/products_provider.dart';
import '../../services/categories_provider.dart';
import '../../models/category_model.dart';
import '../../models/product_model.dart';
import 'product_state.dart';

class ProductCubit extends Cubit<ProductState> {
  ProductCubit() : super(ProductInitial());

  Future<void> loadProducts() async {
    emit(ProductLoading());
    try {
      final products = await ProductsProvider.getAll() ?? [];
      final categories = await CategoriesProvider.getAll() ?? [];
      emit(ProductLoaded(products: products, categories: categories));
    } catch (e) {
      emit(ProductError('Gagal memuat data produk: ${e.toString()}'));
    }
  }

  Future<void> addProduct(ProductModel product) async {
    try {
      await ProductsProvider.insert(product);
      await loadProducts();
    } catch (e) {
      emit(ProductError('Gagal menambahkan produk: ${e.toString()}'));
    }
  }

  Future<void> editProduct(ProductModel product) async {
    try {
      await ProductsProvider.update(product);
      await loadProducts();
    } catch (e) {
      emit(ProductError('Gagal memperbarui produk: ${e.toString()}'));
    }
  }

  Future<void> removeProduct(int id) async {
    try {
      await ProductsProvider.delete(id);
      await loadProducts();
    } catch (e) {
      emit(ProductError('Gagal menghapus produk: ${e.toString()}'));
    }
  }

  Future<void> addCategory(CategoryModel category) async {
    try {
      await CategoriesProvider.insert(category.name);
      await loadProducts();
    } catch (e) {
      emit(ProductError('Gagal menambahkan kategori: ${e.toString()}'));
    }
  }

  Future<void> removeCategory(int id) async {
    try {
      await CategoriesProvider.delete(id);
      await loadProducts();
    } catch (e) {
      emit(ProductError('Gagal menghapus kategori: ${e.toString()}'));
    }
  }

  /// Assign/unassign products for a category. [assignedProductIds] become members;
  /// previous members not in the set are cleared to null category.
  Future<void> setCategoryProducts(int categoryId, Set<int> assignedProductIds) async {
    final current = state;
    if (current is! ProductLoaded) return;

    try {
      for (final product in current.products) {
        final id = product.id;
        if (id == null) continue;

        final shouldBeIn = assignedProductIds.contains(id);
        final isIn = product.categoryId == categoryId;

        if (shouldBeIn && !isIn) {
          await ProductsProvider.update(product.copyWith(categoryId: categoryId));
        } else if (!shouldBeIn && isIn) {
          await ProductsProvider.update(product.copyWith(clearCategoryId: true));
        }
      }
      await loadProducts();
    } catch (e) {
      emit(ProductError('Gagal mengatur produk kategori: ${e.toString()}'));
    }
  }
}

