import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../utilities/themes.dart';
import '../../utilities/currency_format.dart';
import '../../cubit/cashier/cashier_cubit.dart';
import '../../cubit/cashier/cashier_state.dart';
import '../../cubit/settings/settings_cubit.dart';
import '../../cubit/settings/settings_state.dart';
import '../../cubit/dashboard/dashboard_cubit.dart';
import '../../cubit/pending/pending_cubit.dart';
import '../../models/transaction_model.dart';
import '../../services/printer_provider.dart';
import '../../services/settings_provider.dart';
import 'package:intl/intl.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  double _currentPaid = 0;
  String? _selectedPaymentMethod; // Default null (belum ada yang terpilih)
  bool _showTagihanDetails = true;

  double _calculateRoundedAmount(double amount, SettingsState settings) {
    if (!settings.isCashRoundingEnabled || amount <= 0) {
      return amount;
    }
    final bool isRibuan = settings.cashRoundingType.contains('000') ||
        settings.cashRoundingType.toLowerCase().contains('ribuan');
    final int step = isRibuan ? 1000 : 100;
    final int threshold = settings.cashRoundingValue;

    final int intAmount = amount.round();
    final int remainder = intAmount % step;
    if (remainder == 0) return amount;

    if (remainder <= threshold) {
      return (intAmount - remainder).toDouble();
    } else {
      return (intAmount - remainder + step).toDouble();
    }
  }

  @override
  Widget build(BuildContext context) {
    final settingsState = context.watch<SettingsCubit>().state;
    final cashierCubit = context.watch<CashierCubit>();
    final cashierState = cashierCubit.state;

    // Available payment methods
    final activeMethods = settingsState.paymentMethods;
    final List<String> availableOptions = [];
    if (activeMethods['cash'] ?? true) availableOptions.add('Tunai');
    if (activeMethods['qris'] ?? false) availableOptions.add('QRIS');
    if (activeMethods['transfer'] ?? false) availableOptions.add('Transfer Bank');
    if (activeMethods['debit'] ?? false) availableOptions.add('Debit / Kartu Kredit');

    if (availableOptions.isEmpty) {
      availableOptions.add('Tunai');
    }

    // Calculations
    final isTaxEnabled = settingsState.isTaxEnabled;
    final taxRate = settingsState.taxRate;

    final double netAmount = cashierState.subtotal - cashierState.discount;
    final double taxAmount = isTaxEnabled ? (netAmount * (taxRate / 100)) : 0.0;
    final double unroundedTotal = (netAmount + taxAmount) < 0 ? 0.0 : (netAmount + taxAmount);
    final double cashTotal = _calculateRoundedAmount(unroundedTotal, settingsState);

    final double effectiveTotal = _selectedPaymentMethod == 'Tunai' ? cashTotal : unroundedTotal;

    return BlocListener<CashierCubit, CashierState>(
      listener: (context, state) {
        if (state.status == CashierStatus.success) {
          final cartSnapshot = List.of(state.cartItems);
          final settings = context.read<SettingsCubit>().state;
          final now = DateTime.now();
          final draftTx = TransactionModel(
            invoiceNo: 'TRX-${DateFormat('yyyyMMdd').format(now)}',
            subtotal: state.subtotal,
            discount: state.discount,
            tax: settings.isTaxEnabled
                ? ((state.subtotal - state.discount) * (settings.taxRate / 100))
                : 0,
            rounding: 0,
            total: state.paidAmount > 0
                ? (state.subtotal - state.discount +
                    (settings.isTaxEnabled
                        ? ((state.subtotal - state.discount) * (settings.taxRate / 100))
                        : 0))
                : state.subtotal,
            paidAmount: state.paidAmount,
            changeAmount: state.changeAmount,
            paymentMethod: _selectedPaymentMethod ?? 'Tunai',
            status: 2,
            createdAt: now,
            paymentTime: now,
          );

          // Auto-print if configured (best-effort)
          () async {
            try {
              final cfg = await PrinterProvider.instance.loadConfig();
              if (!cfg.isEnabled || !cfg.autoPrint) return;
              final store = await SettingsProvider.getSettings();
              await PrinterProvider.instance.printTransaction(
                transaction: draftTx,
                details: cartSnapshot,
                storeSettings: store,
              );
            } catch (e) {
              print('Auto print failed: $e');
            }
          }();

          context.read<DashboardCubit>().loadDashboard();
          context.read<PendingCubit>().loadPendingTransactions();

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Transaksi Berhasil Diselesaikan!'),
              backgroundColor: AppColors.green,
              behavior: SnackBarBehavior.floating,
            ),
          );

          context.read<CashierCubit>().clearCart();
          Navigator.of(context).popUntil((route) => route.settings.name == '/cashier' || route.isFirst);
        } else if (state.status == CashierStatus.error) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.errorMessage ?? 'Gagal memproses transaksi.'),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      },
      child: Scaffold(
        backgroundColor: Colors.grey.shade50,
        appBar: AppBar(
          title: const Text('Bayar'),
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.pop(context),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.screen_rotation, color: AppColors.textDark),
              onPressed: () {
                final isPortrait = MediaQuery.of(context).orientation == Orientation.portrait;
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
        ),
        body: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Grid Metode Pembayaran
                    const Padding(
                      padding: EdgeInsets.only(left: 4, bottom: 12),
                      child: Text(
                        'PILIH METODE PEMBAYARAN',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textLight,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        childAspectRatio: 2.8,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                      ),
                      itemCount: availableOptions.length,
                      itemBuilder: (context, index) {
                        final method = availableOptions[index];
                        final isSelected = _selectedPaymentMethod == method;

                        return InkWell(
                          onTap: () {
                            setState(() {
                              _selectedPaymentMethod = method;
                              if (method != 'Tunai') {
                                _currentPaid = unroundedTotal;
                              }
                            });
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            decoration: BoxDecoration(
                              color: isSelected ? AppColors.primary : Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected ? AppColors.primary : Colors.grey.shade300,
                                width: isSelected ? 2 : 1,
                              ),
                              boxShadow: [
                                if (isSelected)
                                  BoxShadow(
                                    color: AppColors.primary.withOpacity(0.2),
                                    blurRadius: 8,
                                    offset: const Offset(0, 4),
                                  ),
                              ],
                            ),
                            alignment: Alignment.center,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  method == 'Tunai'
                                      ? Icons.money
                                      : (method.contains('QRIS')
                                          ? Icons.qr_code
                                          : Icons.credit_card),
                                  color: isSelected ? Colors.white : AppColors.textDark,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    method.toUpperCase(),
                                    style: TextStyle(
                                      color: isSelected ? Colors.white : AppColors.textDark,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 24),

                    // Information Box Based on Selection
                    if (_selectedPaymentMethod == null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.amber.shade50,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.amber.shade200),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.touch_app_outlined, color: Colors.amber, size: 28),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Silakan pilih salah satu metode pembayaran di atas terlebih dahulu.',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.black87,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ] else if (_selectedPaymentMethod == 'Tunai') ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.primary.withOpacity(0.2)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.info_outline, color: AppColors.primary, size: 28),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Pembayaran Tunai Terpilih',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                      color: AppColors.textDark,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Klik tombol "Bayar - ${CurrencyFormatter.format(cashTotal)}" di bawah untuk menginput nominal tunai.',
                                    style: const TextStyle(fontSize: 12, color: AppColors.textLight),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ] else ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.green.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.green.withOpacity(0.2)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.check_circle_outline, color: AppColors.green, size: 32),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Pembayaran via ${_selectedPaymentMethod?.toUpperCase()}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                      color: AppColors.textDark,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Tagihan sebesar ${CurrencyFormatter.format(effectiveTotal)} akan langsung tercatat lunas.',
                                    style: const TextStyle(fontSize: 13, color: AppColors.textLight),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),

                    // Expandable Details Tagihan
                    InkWell(
                      onTap: () {
                        setState(() {
                          _showTagihanDetails = !_showTagihanDetails;
                        });
                      },
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _showTagihanDetails ? 'Sembunyikan Tagihan' : 'Lihat Detail Tagihan',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textDark,
                            ),
                          ),
                          Icon(
                            _showTagihanDetails ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                            color: AppColors.textDark,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),

                    if (_showTagihanDetails)
                      Card(
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(color: Colors.grey.shade200),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            children: [
                              _buildRow('Total Item', '${cashierState.totalItems} pcs'),
                              const SizedBox(height: 8),
                              _buildRow('Subtotal', CurrencyFormatter.format(cashierState.subtotal)),
                              if (cashierState.discount > 0) ...[
                                const SizedBox(height: 8),
                                _buildRow('Diskon', '- ${CurrencyFormatter.format(cashierState.discount)}',
                                    isDiscount: true),
                              ],
                              if (isTaxEnabled) ...[
                                const SizedBox(height: 8),
                                _buildRow('PPN (${taxRate.toStringAsFixed(0)}%)',
                                    CurrencyFormatter.format(taxAmount)),
                              ],
                              if (_selectedPaymentMethod == 'Tunai' &&
                                  settingsState.isCashRoundingEnabled &&
                                  cashTotal != unroundedTotal) ...[
                                const SizedBox(height: 8),
                                _buildRow(
                                  'Pembulatan Tunai',
                                  '${cashTotal - unroundedTotal > 0 ? '+' : ''}${CurrencyFormatter.format(cashTotal - unroundedTotal)}',
                                ),
                              ],
                              const Divider(height: 20),
                              _buildRow('Total Final', CurrencyFormatter.format(effectiveTotal),
                                  isBold: true),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),

            // Bottom Bar Action Button
            Container(
              padding: const EdgeInsets.all(16.0),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    offset: const Offset(0, -4),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: SafeArea(
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _selectedPaymentMethod != null ? AppColors.primary : Colors.grey.shade400,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _selectedPaymentMethod == null || cashierState.status == CashierStatus.loading
                        ? null
                        : () {
                            if (_selectedPaymentMethod == 'Tunai') {
                              // Open numpad calculator dialog. Clicking SIMPAN inside will process checkout.
                              _showCashNumpadDialog(
                                context,
                                cashTotal,
                                unroundedTotal,
                                taxRate,
                                isTaxEnabled,
                              );
                            } else {
                              // Non-cash direct checkout
                              context.read<CashierCubit>().setPaidAmount(effectiveTotal);
                              context.read<CashierCubit>().checkout(
                                    _selectedPaymentMethod!,
                                    taxRate: taxRate,
                                    isTaxEnabled: isTaxEnabled,
                                    rounding: 0.0,
                                  );
                            }
                          },
                    child: cashierState.status == CashierStatus.loading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : Text(
                            _selectedPaymentMethod == null
                                ? 'Pilih Metode Pembayaran'
                                : 'Bayar - ${CurrencyFormatter.format(effectiveTotal)}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- KALKULATOR NUMPAD DIALOG UNTUK UANG TUNAI ---
  void _showCashNumpadDialog(
    BuildContext mainContext,
    double cashTotal,
    double unroundedTotal,
    double taxRate,
    bool isTaxEnabled,
  ) {
    String rawInput = "0";

    // Dynamic quick cash options based on total
    final List<double> quickCashOptions = _generateQuickCashSuggestions(cashTotal);

    showDialog(
      context: mainContext,
      barrierDismissible: true,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final double enteredAmount = double.tryParse(rawInput) ?? 0.0;
            final bool isEnough = enteredAmount >= cashTotal;
            final double change = isEnough ? (enteredAmount - cashTotal) : 0.0;
            final double deficit = isEnough ? 0.0 : (cashTotal - enteredAmount);

            void handleKeyTap(String key) {
              setDialogState(() {
                if (key == 'C') {
                  rawInput = "0";
                } else if (key == '⌫') {
                  if (rawInput.length > 1) {
                    rawInput = rawInput.substring(0, rawInput.length - 1);
                  } else {
                    rawInput = "0";
                  }
                } else if (key == '0') {
                  if (rawInput != "0" && rawInput.length < 12) {
                    rawInput += "0";
                  }
                } else {
                  if (rawInput == "0") {
                    rawInput = key;
                  } else if (rawInput.length < 12) {
                    rawInput += key;
                  }
                }
              });
            }

            return Dialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 420),
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header Dialog
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Masukan uang diterima',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textDark,
                          ),
                        ),
                        IconButton(
                          constraints: const BoxConstraints(),
                          padding: EdgeInsets.zero,
                          icon: const Icon(Icons.close, color: Colors.grey),
                          onPressed: () => Navigator.pop(dialogContext),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Display Row: Nominal Diterima & Kembalian/Kekurangan Dinamis
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Expanded(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    CurrencyFormatter.format(enteredAmount),
                                    style: const TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.w900,
                                      color: AppColors.textDark,
                                    ),
                                    maxLines: 1,
                                    softWrap: false,
                                  ),
                                ),
                              ),
                              if (rawInput != "0") ...[
                                const SizedBox(width: 4),
                                IconButton(
                                  constraints: const BoxConstraints(),
                                  padding: EdgeInsets.zero,
                                  icon: const Icon(Icons.backspace_outlined, size: 18, color: Colors.grey),
                                  onPressed: () => handleKeyTap('⌫'),
                                ),
                              ],
                            ],
                          ),
                        ),
                        Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                isEnough ? 'Kembalian:' : 'Kekurangan:',
                                style: const TextStyle(fontSize: 11, color: AppColors.textLight),
                              ),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: Text(
                                  isEnough
                                      ? CurrencyFormatter.format(change)
                                      : '- ${CurrencyFormatter.format(deficit)}',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: isEnough ? AppColors.green : AppColors.error,
                                  ),
                                  maxLines: 1,
                                  softWrap: false,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Quick Cash Chips
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          InkWell(
                            onTap: () {
                              setDialogState(() {
                                rawInput = cashTotal.toStringAsFixed(0);
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              margin: const EdgeInsets.only(right: 8),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.grey.shade300),
                              ),
                              child: const Text(
                                'Uang Pas',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                  color: AppColors.textDark,
                                ),
                              ),
                            ),
                          ),
                          ...quickCashOptions.map((opt) {
                            return InkWell(
                              onTap: () {
                                setDialogState(() {
                                  rawInput = opt.toStringAsFixed(0);
                                });
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                margin: const EdgeInsets.only(right: 8),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: Colors.grey.shade300),
                                ),
                                child: Text(
                                  CurrencyFormatter.formatInt(opt.toInt()),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                    color: AppColors.textDark,
                                  ),
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Numpad Grid (4x3)
                    Table(
                      border: TableBorder.all(color: Colors.grey.shade200, width: 1),
                      children: [
                        TableRow(children: [
                          _buildNumpadCell('1', () => handleKeyTap('1')),
                          _buildNumpadCell('2', () => handleKeyTap('2')),
                          _buildNumpadCell('3', () => handleKeyTap('3')),
                        ]),
                        TableRow(children: [
                          _buildNumpadCell('4', () => handleKeyTap('4')),
                          _buildNumpadCell('5', () => handleKeyTap('5')),
                          _buildNumpadCell('6', () => handleKeyTap('6')),
                        ]),
                        TableRow(children: [
                          _buildNumpadCell('7', () => handleKeyTap('7')),
                          _buildNumpadCell('8', () => handleKeyTap('8')),
                          _buildNumpadCell('9', () => handleKeyTap('9')),
                        ]),
                        TableRow(children: [
                          _buildNumpadCell('C', () => handleKeyTap('C'), isClear: true),
                          _buildNumpadCell('0', () => handleKeyTap('0')),
                          _buildSaveNumpadCell(
                            'SIMPAN',
                            isEnough
                                ? () {
                                    Navigator.pop(dialogContext); // Tutup dialog numpad
                                    
                                    // Set paid amount & proses transaksi langsung!
                                    setState(() {
                                      _currentPaid = enteredAmount;
                                    });
                                    mainContext.read<CashierCubit>().setPaidAmount(enteredAmount);
                                    final double roundingAmount = (cashTotal - unroundedTotal);
                                    mainContext.read<CashierCubit>().checkout(
                                          'Tunai',
                                          taxRate: taxRate,
                                          isTaxEnabled: isTaxEnabled,
                                          rounding: roundingAmount,
                                        );
                                  }
                                : null,
                          ),
                        ]),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  List<double> _generateQuickCashSuggestions(double total) {
    if (total <= 0) return [10000, 20000, 50000];

    final Set<double> suggestions = {};

    final double step5k = (total / 5000).ceil() * 5000.0;
    if (step5k > total) suggestions.add(step5k);

    final double step10k = (total / 10000).ceil() * 10000.0;
    if (step10k > total) suggestions.add(step10k);

    final double step20k = (total / 20000).ceil() * 20000.0;
    if (step20k > total) suggestions.add(step20k);

    final double step50k = (total / 50000).ceil() * 50000.0;
    if (step50k > total) suggestions.add(step50k);

    final double step100k = (total / 100000).ceil() * 100000.0;
    if (step100k > total) suggestions.add(step100k);

    List<double> result = suggestions.toList()..sort();
    if (result.length < 3) {
      if (!result.contains(50000.0)) result.add(50000.0);
      if (!result.contains(75000.0)) result.add(75000.0);
      if (!result.contains(100000.0)) result.add(100000.0);
    }

    return result.take(3).toList();
  }

  Widget _buildNumpadCell(String label, VoidCallback onTap, {bool isClear = false}) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 52,
        alignment: Alignment.center,
        color: isClear ? Colors.grey.shade100 : Colors.white,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: isClear ? AppColors.error : AppColors.textDark,
          ),
        ),
      ),
    );
  }

  Widget _buildSaveNumpadCell(String label, VoidCallback? onTap) {
    final bool isEnabled = onTap != null;
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 52,
        alignment: Alignment.center,
        color: isEnabled ? AppColors.primary : Colors.grey.shade300,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: isEnabled ? Colors.white : Colors.grey.shade600,
          ),
        ),
      ),
    );
  }

  Widget _buildRow(String label, String value, {bool isDiscount = false, bool isBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: isDiscount
                ? AppColors.error
                : (isBold ? AppColors.textDark : AppColors.textLight),
            fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            fontSize: 14,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: isDiscount
                ? AppColors.error
                : (isBold ? AppColors.primary : AppColors.textDark),
            fontSize: isBold ? 16 : 14,
          ),
        ),
      ],
    );
  }
}
