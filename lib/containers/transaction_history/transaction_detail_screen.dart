import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../utilities/themes.dart';
import '../../utilities/currency_format.dart';
import '../../services/reports_provider.dart';
import '../../models/transaction_model.dart';
import '../../models/transaction_detail_model.dart';
import '../../cubit/report/report_cubit.dart';
import '../../cubit/dashboard/dashboard_cubit.dart';
import '../../services/printer_provider.dart';
import '../../services/settings_provider.dart';

class TransactionDetailScreen extends StatelessWidget {
  const TransactionDetailScreen({super.key});

  Future<void> _reprint(
    BuildContext context,
    TransactionModel trx,
    List<TransactionDetailModel> details,
  ) async {
    try {
      final store = await SettingsProvider.getSettings();
      await PrinterProvider.instance.printTransaction(
        transaction: trx,
        details: details,
        storeSettings: store,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Struk dikirim ke printer'),
            backgroundColor: AppColors.green,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal cetak: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final trx = ModalRoute.of(context)!.settings.arguments as TransactionModel;
    final dateStr = DateFormat('dd MMM yyyy HH:mm').format(trx.createdAt);

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Detail Transaksi'),
        elevation: 0,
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
      body: FutureBuilder<List<TransactionDetailModel>?>(
        future: ReportsProvider.getTransactionDetails(trx.id!),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Gagal memuat detail transaksi: ${snapshot.error}',
                style: const TextStyle(color: AppColors.error),
              ),
            );
          }

          final details = snapshot.data ?? [];

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Invoice Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey.shade200),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.02),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                trx.invoiceNo,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textDark,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                dateStr,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textLight,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppColors.green.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'Selesai',
                              style: TextStyle(
                                color: AppColors.green,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Divider(height: 1),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Metode Pembayaran',
                            style: TextStyle(color: AppColors.textLight, fontSize: 13),
                          ),
                          Text(
                            trx.paymentMethod,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.textDark,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Items list Section
                const Text(
                  'Daftar Belanja',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: details.length,
                    separatorBuilder: (context, index) => const Divider(height: 1, indent: 16, endIndent: 16),
                    itemBuilder: (context, index) {
                      final item = details[index];
                      return Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.productName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: AppColors.textDark,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${item.qty}${item.sellUnitName != null && item.sellUnitName!.isNotEmpty ? ' ${item.sellUnitName}' : ''} x ${CurrencyFormatter.format(item.price)}',
                                    style: const TextStyle(
                                      color: AppColors.textLight,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              CurrencyFormatter.format(item.total),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: AppColors.textDark,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 20),

                // Financial Breakdown Section
                const Text(
                  'Rincian Pembayaran',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    children: [
                      _buildPaymentDetailRow('Subtotal', CurrencyFormatter.format(trx.subtotal)),
                      if (trx.discount > 0) ...[
                        const SizedBox(height: 10),
                        _buildPaymentDetailRow('Diskon', '- ${CurrencyFormatter.format(trx.discount)}', isDiscount: true),
                      ],
                      const SizedBox(height: 10),
                      _buildPaymentDetailRow('Pajak', CurrencyFormatter.format(trx.tax)),
                      if (trx.rounding != 0) ...[
                        const SizedBox(height: 10),
                        _buildPaymentDetailRow(
                          'Rounding',
                          '${trx.rounding > 0 ? '+' : ''}${CurrencyFormatter.format(trx.rounding)}',
                        ),
                      ],
                      const SizedBox(height: 12),
                      const Divider(height: 1),
                      const SizedBox(height: 12),
                      _buildPaymentDetailRow('Total', CurrencyFormatter.format(trx.total), isBold: true, isTotal: true),
                    ],
                  ),
                ),
                const SizedBox(height: 32),

                // Refund Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    onPressed: () => _reprint(context, trx, details),
                    icon: const Icon(Icons.print),
                    label: const Text(
                      'Cetak Ulang Struk',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.error,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    onPressed: () => _showCancelTransactionConfirmDialog(context, trx),
                    icon: const Icon(Icons.undo),
                    label: const Text(
                      'Batalkan Transaksi (Refund)',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildPaymentDetailRow(
    String label,
    String value, {
    bool isBold = false,
    bool isDiscount = false,
    bool isTotal = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            color: isBold
                ? AppColors.textDark
                : (isDiscount ? AppColors.error : AppColors.textLight),
            fontSize: isTotal ? 16 : 14,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            color: isTotal
                ? AppColors.primary
                : (isDiscount
                    ? AppColors.error
                    : (isBold ? AppColors.textDark : AppColors.textDark)),
            fontSize: isTotal ? 18 : 14,
          ),
        ),
      ],
    );
  }

  void _showCancelTransactionConfirmDialog(BuildContext context, TransactionModel trx) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          title: const Text('Batalkan Transaksi'),
          content: Text(
            'Apakah Anda yakin ingin membatalkan transaksi "${trx.invoiceNo}"?\n\n'
            'Tindakan ini akan mengembalikan stok produk yang dibeli ke persediaan asal, '
            'dan menghapus data ini dari laporan keuangan.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
              onPressed: () {
                // Call deleteInvoice on parent context's ReportCubit
                context.read<ReportCubit>().deleteInvoice(
                  trx.id!,
                  DateTime(trx.createdAt.year, trx.createdAt.month, trx.createdAt.day, 0, 0, 0),
                  DateTime(trx.createdAt.year, trx.createdAt.month, trx.createdAt.day, 23, 59, 59),
                );
                // Also reload dashboard to reflect the change in metrics
                context.read<DashboardCubit>().loadDashboard();
                
                Navigator.pop(dialogContext); // Close dialog
                Navigator.pop(context); // Close detail screen
                
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Transaksi ${trx.invoiceNo} berhasil dibatalkan.'),
                    backgroundColor: AppColors.error,
                  ),
                );
              },
              child: const Text('Batalkan Transaksi'),
            ),
          ],
        );
      },
    );
  }
}
