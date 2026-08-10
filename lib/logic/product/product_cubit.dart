import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/database/db_helper.dart';
import '../../data/models/category_model.dart';
import '../../data/models/product_model.dart';
import 'product_state.dart';

class ProductCubit extends Cubit<ProductState> {
  ProductCubit() : super(ProductInitial());

  Future<void> loadProducts() async {
    emit(ProductLoading());
    try {
      final products = await DbHelper.instance.getAllProducts();
      final categories = await DbHelper.instance.getAllCategories();
      emit(ProductLoaded(products: products, categories: categories));
    } catch (e) {
      emit(ProductError('Gagal memuat data produk: ${e.toString()}'));
    }
  }

  Future<void> addProduct(ProductModel product) async {
    try {
      await DbHelper.instance.insertProduct(product);
      await loadProducts();
    } catch (e) {
      emit(ProductError('Gagal menambahkan produk: ${e.toString()}'));
    }
  }

  Future<void> editProduct(ProductModel product) async {
    try {
      await DbHelper.instance.updateProduct(product);
      await loadProducts();
    } catch (e) {
      emit(ProductError('Gagal memperbarui produk: ${e.toString()}'));
    }
  }

  Future<void> removeProduct(int id) async {
    try {
      await DbHelper.instance.deleteProduct(id);
      await loadProducts();
    } catch (e) {
      emit(ProductError('Gagal menghapus produk: ${e.toString()}'));
    }
  }

  Future<void> addCategory(CategoryModel category) async {
    try {
      await DbHelper.instance.insertCategory(category);
      await loadProducts();
    } catch (e) {
      emit(ProductError('Gagal menambahkan kategori: ${e.toString()}'));
    }
  }

  Future<void> removeCategory(int id) async {
    try {
      await DbHelper.instance.deleteCategory(id);
      await loadProducts();
    } catch (e) {
      emit(ProductError('Gagal menghapus kategori: ${e.toString()}'));
    }
  }
}
