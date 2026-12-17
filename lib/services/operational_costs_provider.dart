import 'config.dart';

class OperationalCostsProvider {
  static Future<Map<String, dynamic>?> getAll() async {
    try {
      final response = await getDio().get('operational_costs/GetAll.php');
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        if (data['success'] == 1) {
          return Map<String, dynamic>.from(data as Map);
        }
      }
      return null;
    } catch (e) {
      print(e);
      return null;
    }
  }

  static Future<bool> insertFixed({
    required String name,
    required double amount,
    int billingDay = 1,
    bool isActive = true,
  }) async {
    try {
      final response = await getDio().post('operational_costs/FixedInsert.php', data: {
        'name': name,
        'amount': amount,
        'billing_day': billingDay,
        'is_active': isActive ? 1 : 0,
      });
      return response.data != null && response.data['success'] == 1;
    } catch (e) {
      print(e);
      return false;
    }
  }

  static Future<bool> updateFixed({
    required int id,
    required String name,
    required double amount,
    required int billingDay,
    required bool isActive,
  }) async {
    try {
      final response = await getDio().post('operational_costs/FixedUpdate.php', data: {
        'id': id,
        'name': name,
        'amount': amount,
        'billing_day': billingDay,
        'is_active': isActive ? 1 : 0,
      });
      return response.data != null && response.data['success'] == 1;
    } catch (e) {
      print(e);
      return false;
    }
  }

  static Future<bool> deleteFixed(int id) async {
    try {
      final response = await getDio().post('operational_costs/FixedDelete.php', data: {
        'id': id,
      });
      return response.data != null && response.data['success'] == 1;
    } catch (e) {
      print(e);
      return false;
    }
  }

  static Future<bool> insertEntry({
    required String name,
    required double amount,
    required String expenseDate,
    String? notes,
  }) async {
    try {
      final response = await getDio().post('operational_costs/EntryInsert.php', data: {
        'name': name,
        'amount': amount,
        'expense_date': expenseDate,
        if (notes != null) 'notes': notes,
      });
      return response.data != null && response.data['success'] == 1;
    } catch (e) {
      print(e);
      return false;
    }
  }

  static Future<bool> updateEntry({
    required int id,
    required String name,
    required double amount,
    required String expenseDate,
    String? notes,
  }) async {
    try {
      final response = await getDio().post('operational_costs/EntryUpdate.php', data: {
        'id': id,
        'name': name,
        'amount': amount,
        'expense_date': expenseDate,
        if (notes != null) 'notes': notes,
      });
      return response.data != null && response.data['success'] == 1;
    } catch (e) {
      print(e);
      return false;
    }
  }

  static Future<bool> deleteEntry(int id) async {
    try {
      final response = await getDio().post('operational_costs/EntryDelete.php', data: {
        'id': id,
      });
      return response.data != null && response.data['success'] == 1;
    } catch (e) {
      print(e);
      return false;
    }
  }
}
