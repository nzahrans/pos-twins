import 'package:dio/dio.dart';
import '../../data/models/category_model.dart';
import 'config.dart';

class CategoriesProvider {
  static Future<List<CategoryModel>?> getAll() async {
    String url = "categories/GetAll.php";
    try {
      Response response = await getDio().get(url);
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        if (data['success'] == 1 && data['categories'] != null) {
          final list = data['categories'] as List;
          return list.map((json) => CategoryModel.fromMap(json)).toList();
        }
      }
      return null;
    } catch (e) {
      print(e);
      return null;
    }
  }

  static Future<int?> insert(String name) async {
    String url = "categories/Insert.php";
    try {
      var body = {
        "name": name,
      };
      Response response = await getDio().post(url, data: body);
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

  static Future<bool> update(int id, String name) async {
    String url = "categories/Update.php";
    try {
      var body = {
        "id": id,
        "name": name,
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

  static Future<bool> delete(int id) async {
    String url = "categories/Delete.php";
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
}
