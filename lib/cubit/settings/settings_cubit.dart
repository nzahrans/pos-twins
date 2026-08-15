import 'dart:io';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../services/settings_provider.dart';
import '../../services/products_provider.dart';
import 'settings_state.dart';

class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit() : super(SettingsState());

  Future<void> loadSettings() async {
    emit(state.copyWith(status: SettingsStatus.loading));
    try {
      final data = await SettingsProvider.getSettings();
      if (data != null) {
        final Map<String, bool> paymentMethods = {
          'cash': _parseBool(data['payment_method_cash']),
          'qris': _parseBool(data['payment_method_qris']),
          'transfer': _parseBool(data['payment_method_transfer']),
          'debit': _parseBool(data['payment_method_debit']),
        };

        emit(SettingsState(
          status: SettingsStatus.success,
          storeName: data['store_name'] ?? 'Warung Twins',
          storeAddress: data['store_address'] ?? 'Jl. Raya Kebon Jeruk No. 12, Jakarta',
          storePhone: data['store_phone'] ?? '081234567890',
          logoPath: data['logo_path'] ?? '',
          isTaxEnabled: _parseBool(data['is_tax_enabled']),
          taxRate: double.tryParse(data['tax_rate'].toString()) ?? 11.0,
          currency: data['currency'] ?? 'Rp',
          paymentMethods: paymentMethods,
          isCashRoundingEnabled: _parseBool(data['is_cash_rounding_enabled']),
          cashRoundingType: data['cash_rounding_type'] ?? '00 - Ratusan',
          cashRoundingValue: int.tryParse(data['cash_rounding_value'].toString()) ?? 60,
        ));
      } else {
        emit(state.copyWith(
          status: SettingsStatus.error,
          errorMessage: 'Gagal mengambil data pengaturan dari server.',
        ));
      }
    } catch (e) {
      emit(state.copyWith(
        status: SettingsStatus.error,
        errorMessage: 'Terjadi kesalahan: ${e.toString()}',
      ));
    }
  }

  Future<bool> saveSettings({
    required String storeName,
    required String storeAddress,
    required String storePhone,
    required String logoPath,
    required bool isTaxEnabled,
    required double taxRate,
    required String currency,
    required Map<String, bool> paymentMethods,
    required bool isCashRoundingEnabled,
    required String cashRoundingType,
    required int cashRoundingValue,
  }) async {
    emit(state.copyWith(status: SettingsStatus.loading));
    try {
      final Map<String, dynamic> body = {
        'store_name': storeName,
        'store_address': storeAddress,
        'store_phone': storePhone,
        'logo_path': logoPath,
        'is_tax_enabled': isTaxEnabled ? '1' : '0',
        'tax_rate': taxRate.toString(),
        'currency': currency,
        'payment_method_cash': (paymentMethods['cash'] ?? false) ? '1' : '0',
        'payment_method_qris': (paymentMethods['qris'] ?? false) ? '1' : '0',
        'payment_method_transfer': (paymentMethods['transfer'] ?? false) ? '1' : '0',
        'payment_method_debit': (paymentMethods['debit'] ?? false) ? '1' : '0',
        'is_cash_rounding_enabled': isCashRoundingEnabled ? '1' : '0',
        'cash_rounding_type': cashRoundingType,
        'cash_rounding_value': cashRoundingValue.toString(),
      };

      final success = await SettingsProvider.updateSettings(body);
      if (success) {
        emit(SettingsState(
          status: SettingsStatus.success,
          storeName: storeName,
          storeAddress: storeAddress,
          storePhone: storePhone,
          logoPath: logoPath,
          isTaxEnabled: isTaxEnabled,
          taxRate: taxRate,
          currency: currency,
          paymentMethods: paymentMethods,
          isCashRoundingEnabled: isCashRoundingEnabled,
          cashRoundingType: cashRoundingType,
          cashRoundingValue: cashRoundingValue,
        ));
        return true;
      } else {
        emit(state.copyWith(
          status: SettingsStatus.error,
          errorMessage: 'Gagal menyimpan pengaturan ke server.',
        ));
        return false;
      }
    } catch (e) {
      emit(state.copyWith(
        status: SettingsStatus.error,
        errorMessage: 'Terjadi kesalahan: ${e.toString()}',
      ));
      return false;
    }
  }

  Future<String?> uploadLogo(File file) async {
    try {
      final uploadedPath = await ProductsProvider.uploadImage(file);
      if (uploadedPath != null) {
        return uploadedPath;
      }
      return null;
    } catch (e) {
      print("[SettingsCubit] Gagal mengunggah logo: $e");
      return null;
    }
  }

  bool _parseBool(dynamic value) {
    if (value == null) return false;
    if (value is bool) return value;
    final str = value.toString().trim();
    return str == '1' || str.toLowerCase() == 'true';
  }
}
