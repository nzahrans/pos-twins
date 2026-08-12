import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../utilities/themes.dart';
import '../../utilities/currency_format.dart';
import '../../services/reports_provider.dart';
import '../../models/transaction_model.dart';
import '../../models/transaction_detail_model.dart';
import '../../cubit/report/report_cubit.dart';
import '../../cubit/report/report_state.dart';
import '../../cubit/dashboard/dashboard_cubit.dart';
import '../dashboard/app_drawer.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  String _activeFilter = 'today';
  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _applyFilter('today');
  }

  void _applyFilter(String filter) {
    final now = DateTime.now();
    DateTime start;
    DateTime end = DateTime(now.year, now.month, now.day, 23, 59, 59);

    switch (filter) {
      case 'yesterday':
        final yesterday = now.subtract(const Duration(days: 1));
        start = DateTime(yesterday.year, yesterday.month, yesterday.day, 0, 0, 0);
        end = DateTime(yesterday.year, yesterday.month, yesterday.day, 23, 59, 59);
        break;
      case 'week':
        final weekAgo = now.subtract(const Duration(days: 6));
        start = DateTime(weekAgo.year, weekAgo.month, weekAgo.day, 0, 0, 0);
        break;
      case 'month':
        start = DateTime(now.year, now.month, 1, 0, 0, 0);
        break;
      case 'today':
      default:
        start = DateTime(now.year, now.month, now.day, 0, 0, 0);
        break;
    }

    setState(() {
      _activeFilter = filter;
      _startDate = start;
      _endDate = end;
    });

    context.read<ReportCubit>().loadReports(start: start, end: end);
  }

  Future<void> _selectCustomDateRange(BuildContext context) async {
    final reportCubit = context.read<ReportCubit>();
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      initialDateRange: DateTimeRange(start: _startDate, end: _endDate),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              onSurface: AppColors.textDark,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      final start = DateTime(picked.start.year, picked.start.month, picked.start.day, 0, 0, 0);
      final end = DateTime(picked.end.year, picked.end.month, picked.end.day, 23, 59, 59);

      setState(() {
        _activeFilter = 'custom';
        _startDate = start;
        _endDate = end;
      });

      reportCubit.loadReports(start: start, end: end);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('dd MMM yyyy');

    return Scaffold(
      drawer: const AppDrawer(currentRoute: '/report'),
      appBar: AppBar(
        title: const Text('Laporan Penjualan'),
      ),
      body: Column(
        children: [
          // Filter Row
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildFilterChip('Hari Ini', 'today'),
                      const SizedBox(width: 8),
                      _buildFilterChip('Kemarin', 'yesterday'),
                      const SizedBox(width: 8),
                      _buildFilterChip('7 Hari', 'week'),
                      const SizedBox(width: 8),
                      _buildFilterChip('Bulan Ini', 'month'),
                      const SizedBox(width: 8),
                      _buildFilterChip('Kustom', 'custom', isCustom: true),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.calendar_today, size: 14, color: AppColors.textLight),
                    const SizedBox(width: 8),
                    Text(
                      '${dateFormat.format(_startDate)} - ${dateFormat.format(_endDate)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.textLight,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Main contents
          Expanded(
            child: BlocBuilder<ReportCubit, ReportState>(
              builder: (context, state) {
                if (state is ReportLoading) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (state is ReportError) {
                  return Center(child: Text(state.message));
                }

                if (state is ReportLoaded) {
                  return SingleChildScrollView(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Financial Grid
                          _buildFinanceSummary(state),
                          const SizedBox(height: 24),

                          // Best sellers
                          _buildBestSellers(state.bestSellers),
                          const SizedBox(height: 24),

                          // Transaction History
                          const Text(
                            'Riwayat Transaksi',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textDark),
                          ),
                          const SizedBox(height: 12),
                          _buildTransactionHistory(state.transactions),
                        ],
                      ),
                    ),
                  );
                }

                return const SizedBox.shrink();
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String key, {bool isCustom = false}) {
    final isSelected = _activeFilter == key;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        if (selected) {
          if (isCustom) {
            _selectCustomDateRange(context);
          } else {
            _applyFilter(key);
          }
        }
      },
      selectedColor: AppColors.primary.withOpacity(0.2),
      checkmarkColor: AppColors.primary,
      labelStyle: TextStyle(
        color: isSelected ? AppColors.primary : AppColors.textDark,
        fontWeight: FontWeight.bold,
        fontSize: 12,
      ),
    );
  }

  Widget _buildFinanceSummary(ReportLoaded state) {
    return Column(
      children: [
        // Revenue Card (Large)
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.monetization_on_outlined, color: AppColors.primary),
                  SizedBox(width: 8),
                  Text(
                    'Total Omset Penjualan',
                    style: TextStyle(color: AppColors.textLight, fontSize: 13, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                CurrencyFormatter.format(state.totalRevenue),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: AppColors.primary,
                ),
              ),
              if (state.totalDiscount > 0) ...[
                const SizedBox(height: 4),
                Text(
                  'Termasuk diskon diberikan: ${CurrencyFormatter.format(state.totalDiscount)}',
                  style: const TextStyle(fontSize: 11, color: AppColors.error, fontWeight: FontWeight.bold),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Cost & Profit row
        Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Total Modal (HPP)', style: TextStyle(color: AppColors.textLight, fontSize: 12)),
                    const SizedBox(height: 8),
                    Text(
                      CurrencyFormatter.format(state.totalCost),
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textDark),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Laba Bersih', style: TextStyle(color: AppColors.textLight, fontSize: 12)),
                    const SizedBox(height: 8),
                    Text(
                      CurrencyFormatter.format(state.totalProfit),
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.green),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildBestSellers(List<Map<String, dynamic>> bestSellers) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Produk Terlaris',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.textDark),
            ),
            const SizedBox(height: 16),
            if (bestSellers.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Text('Belum ada data barang terjual', style: TextStyle(color: Colors.grey)),
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: bestSellers.length,
                itemBuilder: (context, index) {
                  final item = bestSellers[index];
                  final name = item['name'] as String;
                  final qty = item['total_qty'] as int;
                  final sales = (item['total_sales'] as num).toDouble();

                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: AppColors.primary.withOpacity(0.1),
                      child: Text('${index + 1}', style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                    ),
                    title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('Terjual: $qty'),
                    trailing: Text(
                      CurrencyFormatter.format(sales),
                      style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTransactionHistory(List<TransactionModel> transactions) {
    if (transactions.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32.0),
          child: Text('Tidak ada riwayat transaksi.', style: TextStyle(color: Colors.grey)),
        ),
      );
    }

    final timeFormat = DateFormat('HH:mm');

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: transactions.length,
      itemBuilder: (context, index) {
        final trx = transactions[index];

        return Card(
          elevation: 0,
          margin: const EdgeInsets.only(bottom: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: Colors.grey.shade200),
          ),
          child: ListTile(
            title: Text(
              trx.invoiceNo,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            subtitle: Text(
              '${timeFormat.format(trx.createdAt)} • Tunai • Kembalian: ${CurrencyFormatter.format(trx.changeAmount)}',
              style: const TextStyle(fontSize: 11),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  CurrencyFormatter.format(trx.total),
                  style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.primary, fontSize: 14),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.chevron_right, color: Colors.grey),
              ],
            ),
            onTap: () {
              _showInvoiceDetailsDialog(context, trx);
            },
          ),
        );
      },
    );
  }

  void _showInvoiceDetailsDialog(BuildContext context, TransactionModel trx) {
    showDialog(
      context: context,
      builder: (context) {
        return FutureBuilder<List<TransactionDetailModel>?>(
          future: ReportsProvider.getTransactionDetails(trx.id!),
          builder: (context, snapshot) {
            final details = snapshot.data ?? [];
            return AlertDialog(
              backgroundColor: Colors.white,
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(trx.invoiceNo, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(
                    DateFormat('dd MMM yyyy HH:mm').format(trx.createdAt),
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
              content: SizedBox(
                width: double.maxFinite,
                child: snapshot.connectionState == ConnectionState.waiting
                    ? const Center(child: CircularProgressIndicator())
                    : snapshot.hasError
                        ? Text('Gagal memuat detail: ${snapshot.error}')
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Divider(),
                              const Text('Daftar Belanja:', style: TextStyle(fontWeight: FontWeight.bold)),
                              const SizedBox(height: 8),
                              Flexible(
                                child: ListView.builder(
                                  shrinkWrap: true,
                                  itemCount: details.length,
                                  itemBuilder: (context, index) {
                                    final item = details[index];
                                    return Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 4),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              '${item.productName} (x${item.qty})',
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          Text(CurrencyFormatter.format(item.total)),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ),
                              const Divider(),
                              const SizedBox(height: 8),
                              _buildPopupDetailRow('Subtotal', CurrencyFormatter.format(trx.subtotal)),
                              if (trx.discount > 0)
                                _buildPopupDetailRow('Diskon', '- ${CurrencyFormatter.format(trx.discount)}'),
                              _buildPopupDetailRow(
                                'TOTAL',
                                CurrencyFormatter.format(trx.total),
                                isBold: true,
                              ),
                              const SizedBox(height: 8),
                              _buildPopupDetailRow('Bayar (Tunai)', CurrencyFormatter.format(trx.paidAmount)),
                              _buildPopupDetailRow('Kembalian', CurrencyFormatter.format(trx.changeAmount)),
                            ],
                          ),
              ),
              actions: [
                // Refund / Delete invoice button
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: AppColors.error),
                  onPressed: () {
                    Navigator.pop(context); // close details popup
                    _showCancelTransactionConfirmDialog(context, trx);
                  },
                  child: const Text('Batalkan Transaksi (Refund)'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Tutup'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildPopupDetailRow(String label, String value, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontWeight: isBold ? FontWeight.bold : FontWeight.normal)),
          Text(value, style: TextStyle(fontWeight: isBold ? FontWeight.bold : FontWeight.normal)),
        ],
      ),
    );
  }

  void _showCancelTransactionConfirmDialog(BuildContext context, TransactionModel trx) {
    showDialog(
      context: context,
      builder: (context) {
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
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
              onPressed: () {
                context.read<ReportCubit>().deleteInvoice(trx.id!, _startDate, _endDate);
                // Also reload dashboard
                context.read<DashboardCubit>().loadDashboard();
                Navigator.pop(context);
              },
              child: const Text('Batalkan Transaksi'),
            ),
          ],
        );
      },
    );
  }
}
