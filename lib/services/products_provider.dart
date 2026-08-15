import 'dart:io';
import 'package:dio/dio.dart';
import '../models/product_model.dart';
import 'config.dart';

class ProductsProvider {
  static Future<List<ProductModel>?> getAll() async {
    String url = "products/GetAll.php";
    try {
      Response response = await getDio().get(url);
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        if (data['success'] == 1 && data['products'] != null) {
          final list = data['products'] as List;
          return list.map((json) => ProductModel.fromMap(json)).toList();
        }
      }
      return null;
    } catch (e) {
      print(e);
      return null;
    }
  }

  static Future<int?> insert(ProductModel product) async {
    String url = "products/Insert.php";
    try {
      // Convert model to map, removing ID since it will be auto-incremented by MySQL
      final map = product.toMap();
      map.remove('id');
      
      Response response = await getDio().post(url, data: map);
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        if (data['success'] == 1 && data['id'] != null) {
          return int.tryParse(data['id'].toString());
        }
      }
      return null;
    } catch (e) {
      print(e);
      return null;
    }
  }

  static Future<bool> update(ProductModel product) async {
    String url = "products/Update.php";
    try {
      Response response = await getDio().post(url, data: product.toMap());
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        return data['success'] == 1;
      }
      return false;
    } catch (e) {
      print(e);
      return false;
    }
  }

  static Future<bool> delete(int id) async {
    String url = "products/Delete.php";
    try {
      var body = {
        "id": id,
      };
      Response response = await getDio().post(url, data: body);
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        return data['success'] == 1;
      }
      return false;
    } catch (e) {
      print(e);
      return false;
    }
  }

  static Future<String?> uploadImage(File file) async {
    String url = "upload_image.php";
    try {
      String fileName = file.path.split('/').last;
      FormData formData = FormData.fromMap({
        "image": await MultipartFile.fromFile(file.path, filename: fileName),
        "type": "products",
      });
      
      Response response = await getDio().post(url, data: formData);
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        if (data['success'] == 1 && data['file_path'] != null) {
          return data['file_path'] as String;
        }
      }
      return null;
    } catch (e) {
      print(e);
      return null;
    }
  }
}
