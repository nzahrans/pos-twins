import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../utilities/themes.dart';
import '../../utilities/currency_format.dart';
import '../../cubit/report/report_cubit.dart';
import '../../cubit/report/report_state.dart';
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
                          _buildFinanceSummary(state),
                          const SizedBox(height: 20),
                          _buildSectionCard(
                            title: 'Metode Pembayaran',
                            child: state.paymentMethods.isEmpty
                                ? const _EmptyHint('Belum ada transaksi')
                                : Column(
                                    children: state.paymentMethods.map((item) {
                                      return _kvRow(
                                        item['payment_method']?.toString() ?? '-',
                                        CurrencyFormatter.format(
                                          (item['total_sales'] as num?)?.toDouble() ?? 0,
                                        ),
                                        subtitle: '${item['trx_count'] ?? 0} transaksi',
                                      );
                                    }).toList(),
                                  ),
                          ),
                          const SizedBox(height: 16),
                          _buildSectionCard(
                            title: 'Laporan Diskon',
                            child: Column(
                              children: [
                                _kvRow(
                                  'Total diskon diberikan',
                                  CurrencyFormatter.format(state.totalDiscount),
                                ),
                                _kvRow(
                                  'Transaksi ber-diskon',
                                  '${state.discountReport['trx_with_discount'] ?? 0}',
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          _buildSectionCard(
                            title: 'Penjualan per Kategori',
                            child: state.byCategory.isEmpty
                                ? const _EmptyHint('Belum ada data')
                                : Column(
                                    children: state.byCategory.map((item) {
                                      return _kvRow(
                                        item['category_name']?.toString() ?? '-',
                                        CurrencyFormatter.format(
                                          (item['total_sales'] as num?)?.toDouble() ?? 0,
                                        ),
                                        subtitle:
                                            'Qty ${item['total_qty'] ?? 0} • Laba ${CurrencyFormatter.format((item['profit'] as num?)?.toDouble() ?? 0)}',
                                      );
                                    }).toList(),
                                  ),
                          ),
                          const SizedBox(height: 16),
                          _buildSectionCard(
                            title: 'Penjualan per Produk',
                            child: state.byProduct.isEmpty
                                ? const _EmptyHint('Belum ada data')
                                : Column(
                                    children: [
                                      for (int i = 0; i < state.byProduct.length; i++)
                                        _kvRow(
                                          '${i + 1}. ${state.byProduct[i]['name']}',
                                          CurrencyFormatter.format(
                                            (state.byProduct[i]['total_sales'] as num?)
                                                    ?.toDouble() ??
                                                0,
                                          ),
                                          subtitle:
                                              'Qty ${state.byProduct[i]['total_qty'] ?? 0}',
                                        ),
                                    ],
                                  ),
                          ),
                          const SizedBox(height: 16),
                          _buildSectionCard(
                            title: 'Biaya Operasional (periode ini)',
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _kvRow(
                                  'Biaya tetap (tgl potong)',
                                  CurrencyFormatter.format(state.operationalCostFixed),
                                ),
                                _kvRow(
                                  'Pengeluaran dadakan',
                                  CurrencyFormatter.format(state.operationalCostVariable),
                                ),
                                const Divider(),
                                _kvRow(
                                  'Total biaya operasional',
                                  CurrencyFormatter.format(state.operationalCost),
                                  emphasize: true,
                                ),
                                if (state.opexFixedItems.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  const Text('Rincian tetap:', style: TextStyle(fontSize: 12, color: Colors.grey)),
                                  ...state.opexFixedItems.map((e) => _kvRow(
                                        e['name']?.toString() ?? '-',
                                        CurrencyFormatter.format(
                                          (e['allocated_amount'] as num?)?.toDouble() ?? 0,
                                        ),
                                        subtitle:
                                            'Tiap tgl ${e['billing_day'] ?? '-'} • ${CurrencyFormatter.format((e['monthly_amount'] as num?)?.toDouble() ?? 0)}/bln',
                                      )),
                                ],
                                if (state.opexVariableItems.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  const Text('Rincian dadakan:', style: TextStyle(fontSize: 12, color: Colors.grey)),
                                  ...state.opexVariableItems.map((e) => _kvRow(
                                        e['name']?.toString() ?? '-',
                                        CurrencyFormatter.format(
                                          (e['amount'] as num?)?.toDouble() ?? 0,
                                        ),
                                        subtitle: e['expense_date']?.toString(),
                                      )),
                                ],
                                const SizedBox(height: 8),
                                TextButton.icon(
                                  onPressed: () =>
                                      Navigator.pushNamed(context, '/operational-costs'),
                                  icon: const Icon(Icons.edit_note, size: 18),
                                  label: const Text('Kelola biaya operasional'),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: () {
                                Navigator.pushNamed(context, '/transactions');
                              },
                              icon: const Icon(Icons.receipt_long),
                              label: const Text(
                                'Lihat Riwayat Transaksi',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                            ),
                          ),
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
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  CurrencyFormatter.format(state.totalRevenue),
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${state.trxCount} transaksi',
                style: const TextStyle(fontSize: 12, color: AppColors.textLight),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _miniStat('Modal (HPP)', CurrencyFormatter.format(state.totalCost), AppColors.textDark),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _miniStat(
                'Laba Kotor',
                CurrencyFormatter.format(state.totalProfit),
                AppColors.green,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _miniStat(
                'Biaya Operasional',
                CurrencyFormatter.format(state.operationalCost),
                Colors.orange.shade800,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _miniStat(
                'Laba Setelah Opex',
                CurrencyFormatter.format(state.netProfitAfterOpex),
                AppColors.primary,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _miniStat(String title, String value, Color valueColor) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: AppColors.textLight, fontSize: 12)),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: valueColor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard({required String title, required Widget child}) {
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
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }

  Widget _kvRow(String label, String value, {String? subtitle, bool emphasize = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontWeight: emphasize ? FontWeight.bold : FontWeight.w500,
                    fontSize: 13,
                  ),
                ),
                if (subtitle != null && subtitle.isNotEmpty)
                  Text(subtitle, style: const TextStyle(fontSize: 11, color: Colors.grey)),
              ],
            ),
          ),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                value,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: emphasize ? 14 : 13,
                  color: AppColors.textDark,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyHint extends StatelessWidget {
  final String text;
  const _EmptyHint(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Text(text, style: const TextStyle(color: Colors.grey)),
    );
  }
}
