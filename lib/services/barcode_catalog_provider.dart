import 'package:dio/dio.dart';

class BarcodeCatalogResult {
  final String barcode;
  final String? name;
  final String? brand;
  final String? quantity;
  final String source;

  BarcodeCatalogResult({
    required this.barcode,
    this.name,
    this.brand,
    this.quantity,
    required this.source,
  });

  String? get suggestedName {
    final n = name?.trim();
    final b = brand?.trim();
    if (n != null && n.isNotEmpty && b != null && b.isNotEmpty) {
      if (n.toLowerCase().contains(b.toLowerCase())) return n;
      return '$b $n';
    }
    if (n != null && n.isNotEmpty) return n;
    if (b != null && b.isNotEmpty) return b;
    return null;
  }
}

/// Lookup nama produk dari katalog publik (bukan DB toko).
class BarcodeCatalogProvider {
  static Dio _dio() {
    return Dio(BaseOptions(
      connectTimeout: const Duration(seconds: 12),
      receiveTimeout: const Duration(seconds: 12),
      headers: {
        // Open Food Facts meminta User-Agent yang jelas
        'User-Agent': 'posTWINS/1.0 (Flutter; warung-pos)',
      },
    ));
  }

  static Future<BarcodeCatalogResult?> lookup(String barcode) async {
    final code = barcode.trim();
    if (code.isEmpty) return null;

    final food = await _lookupOpenFacts(
      code,
      'https://world.openfoodfacts.org/api/v2/product/$code.json',
      'Open Food Facts',
    );
    if (food?.suggestedName != null) return food;

    final products = await _lookupOpenFacts(
      code,
      'https://world.openproductsfacts.org/api/v0/product/$code.json',
      'Open Products Facts',
    );
    if (products?.suggestedName != null) return products;

    final beauty = await _lookupOpenFacts(
      code,
      'https://world.openbeautyfacts.org/api/v0/product/$code.json',
      'Open Beauty Facts',
    );
    if (beauty?.suggestedName != null) return beauty;

    return food ?? products ?? beauty;
  }

  static Future<BarcodeCatalogResult?> _lookupOpenFacts(
    String code,
    String url,
    String source,
  ) async {
    try {
      final response = await _dio().get(url);
      if (response.statusCode != 200 || response.data is! Map) return null;

      final data = Map<String, dynamic>.from(response.data as Map);
      final status = data['status'];
      // v0: status == 1; v2: status == 'success' or product present
      final productRaw = data['product'];
      if (productRaw is! Map) {
        if (status == 0 || status == 'failure') return null;
        return null;
      }
      final product = Map<String, dynamic>.from(productRaw);

      String? pickName() {
        final candidates = [
          product['product_name_id'],
          product['product_name_en'],
          product['product_name'],
          product['generic_name_id'],
          product['generic_name'],
        ];
        for (final c in candidates) {
          if (c is String && c.trim().isNotEmpty) return c.trim();
        }
        return null;
      }

      String? pickBrand() {
        final brands = product['brands'];
        if (brands is String && brands.trim().isNotEmpty) {
          return brands.split(',').first.trim();
        }
        return null;
      }

      final name = pickName();
      final brand = pickBrand();
      final qty = product['quantity'] is String ? product['quantity'] as String : null;

      if ((name == null || name.isEmpty) && (brand == null || brand.isEmpty)) {
        return null;
      }

      return BarcodeCatalogResult(
        barcode: code,
        name: name,
        brand: brand,
        quantity: qty,
        source: source,
      );
    } catch (_) {
      return null;
    }
  }
}
