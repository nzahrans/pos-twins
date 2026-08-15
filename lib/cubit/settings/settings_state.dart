enum SettingsStatus { initial, loading, success, error }

class SettingsState {
  final SettingsStatus status;
  final String storeName;
  final String storeAddress;
  final String storePhone;
  final String logoPath;
  final bool isTaxEnabled;
  final double taxRate;
  final String currency;
  final Map<String, bool> paymentMethods;
  final bool isCashRoundingEnabled;
  final String cashRoundingType;
  final int cashRoundingValue;
  final String? errorMessage;

  SettingsState({
    this.status = SettingsStatus.initial,
    this.storeName = 'Warung Twins',
    this.storeAddress = 'Jl. Raya Kebon Jeruk No. 12, Jakarta',
    this.storePhone = '081234567890',
    this.logoPath = '',
    this.isTaxEnabled = true,
    this.taxRate = 11.0,
    this.currency = 'Rp',
    this.paymentMethods = const {
      'cash': true,
      'qris': true,
      'transfer': false,
      'debit': false,
    },
    this.isCashRoundingEnabled = false,
    this.cashRoundingType = '00 - Ratusan',
    this.cashRoundingValue = 60,
    this.errorMessage,
  });

  SettingsState copyWith({
    SettingsStatus? status,
    String? storeName,
    String? storeAddress,
    String? storePhone,
    String? logoPath,
    bool? isTaxEnabled,
    double? taxRate,
    String? currency,
    Map<String, bool>? paymentMethods,
    bool? isCashRoundingEnabled,
    String? cashRoundingType,
    int? cashRoundingValue,
    String? errorMessage,
  }) {
    return SettingsState(
      status: status ?? this.status,
      storeName: storeName ?? this.storeName,
      storeAddress: storeAddress ?? this.storeAddress,
      storePhone: storePhone ?? this.storePhone,
      logoPath: logoPath ?? this.logoPath,
      isTaxEnabled: isTaxEnabled ?? this.isTaxEnabled,
      taxRate: taxRate ?? this.taxRate,
      currency: currency ?? this.currency,
      paymentMethods: paymentMethods ?? this.paymentMethods,
      isCashRoundingEnabled: isCashRoundingEnabled ?? this.isCashRoundingEnabled,
      cashRoundingType: cashRoundingType ?? this.cashRoundingType,
      cashRoundingValue: cashRoundingValue ?? this.cashRoundingValue,
      errorMessage: errorMessage,
    );
  }
}
