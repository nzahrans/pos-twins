import 'package:flutter_test/flutter_test.dart';
import 'package:pos_twins/core/utils/currency_formatter.dart';
import 'package:pos_twins/data/models/product_model.dart';
import 'package:pos_twins/data/models/category_model.dart';

void main() {
  group('Currency Formatter Tests', () {
    test('Format double value to Rupiah', () {
      expect(CurrencyFormatter.format(15000), 'Rp 15.000');
      expect(CurrencyFormatter.format(0), 'Rp 0');
      expect(CurrencyFormatter.format(1250500), 'Rp 1.250.500');
    });

    test('Format int value to Rupiah', () {
      expect(CurrencyFormatter.formatInt(50000), 'Rp 50.000');
    });
  });

  group('Model Mapping Tests', () {
    test('Category model maps to/from DB Map correctly', () {
      final category = CategoryModel(id: 1, name: 'Sembako');
      final map = category.toMap();

      expect(map['id'], 1);
      expect(map['name'], 'Sembako');

      final fromMap = CategoryModel.fromMap(map);
      expect(fromMap.id, 1);
      expect(fromMap.name, 'Sembako');
    });

    test('Product model maps to/from DB Map correctly', () {
      final product = ProductModel(
        id: 2,
        sku: '12345678',
        name: 'Minyak Goreng 1L',
        hpp: 12000.0,
        price: 15000.0,
        stock: 25,
        categoryId: 1,
        imagePath: '/path/to/img.png',
      );

      final map = product.toMap();
      expect(map['id'], 2);
      expect(map['sku'], '12345678');
      expect(map['name'], 'Minyak Goreng 1L');
      expect(map['hpp'], 12000.0);
      expect(map['price'], 15000.0);
      expect(map['stock'], 25);
      expect(map['category_id'], 1);
      expect(map['image_path'], '/path/to/img.png');

      final fromMap = ProductModel.fromMap(map);
      expect(fromMap.id, 2);
      expect(fromMap.sku, '12345678');
      expect(fromMap.name, 'Minyak Goreng 1L');
      expect(fromMap.hpp, 12000.0);
      expect(fromMap.price, 15000.0);
      expect(fromMap.stock, 25);
      expect(fromMap.categoryId, 1);
      expect(fromMap.imagePath, '/path/to/img.png');
    });
  });
}
