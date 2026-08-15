import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../utilities/themes.dart';
import '../../utilities/currency_format.dart';
import '../../cubit/report/report_cubit.dart';
import '../../cubit/report/report_state.dart';
import '../dashboard/app_drawer.dart';

class TransactionHistoryScreen extends StatefulWidget {
  const TransactionHistoryScreen({super.key});

  @override
  State<TransactionHistoryScreen> createState() => _TransactionHistoryScreenState();
}

class _TransactionHistoryScreenState extends State<TransactionHistoryScreen> {
  String _activeFilter = 'today';
  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now();
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _applyFilter('today');
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
      drawer: const AppDrawer(currentRoute: '/transactions'),
      appBar: AppBar(
        title: const Text('Riwayat Transaksi'),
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
          // Filter & Search Row
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              children: [
                // Filter chips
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
                // Date label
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
                const SizedBox(height: 12),
                // Search Input
                Container(
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) {
                      setState(() {
                        _searchQuery = value;
                      });
                    },
                    decoration: InputDecoration(
                      hintText: 'Cari nomor invoice...',
                      prefixIcon: const Icon(Icons.search, color: AppColors.textLight, size: 20),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, color: AppColors.textLight, size: 20),
                              onPressed: () {
                                _searchController.clear();
                                setState(() {
                                  _searchQuery = '';
                                });
                              },
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Main Contents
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
                  // Filter and sort transactions based on search query and ID/sequence descending
                  final filteredTransactions = state.transactions.where((trx) {
                    return trx.invoiceNo.toLowerCase().contains(_searchQuery.toLowerCase());
                  }).toList();

                  filteredTransactions.sort((a, b) {
                    if (a.id != null && b.id != null) {
                      return b.id!.compareTo(a.id!);
                    }
                    final seqA = int.tryParse(a.invoiceNo.split('-').last) ?? 0;
                    final seqB = int.tryParse(b.invoiceNo.split('-').last) ?? 0;
                    if (seqA != seqB) {
                      return seqB.compareTo(seqA);
                    }
                    return b.createdAt.compareTo(a.createdAt);
                  });

                  return RefreshIndicator(
                    onRefresh: () => context.read<ReportCubit>().loadReports(start: _startDate, end: _endDate),
                    child: filteredTransactions.isEmpty
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: [
                              SizedBox(height: MediaQuery.of(context).size.height * 0.2),
                              Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(32.0),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.receipt_long_outlined, size: 64, color: Colors.grey.shade300),
                                      const SizedBox(height: 16),
                                      Text(
                                        _searchQuery.isNotEmpty
                                            ? 'Tidak ada transaksi dengan nomor invoice tersebut.'
                                            : 'Tidak ada riwayat transaksi pada periode ini.',
                                        style: const TextStyle(color: Colors.grey),
                                        textAlign: TextAlign.center,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(16.0),
                            physics: const AlwaysScrollableScrollPhysics(),
                            itemCount: filteredTransactions.length,
                            itemBuilder: (context, index) {
                              final trx = filteredTransactions[index];
                              final timeFormat = DateFormat('HH:mm');

                              return Card(
                                elevation: 0,
                                margin: const EdgeInsets.only(bottom: 8),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  side: BorderSide(color: Colors.grey.shade200),
                                ),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                                  title: Text(
                                    trx.invoiceNo,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const SizedBox(height: 4),
                                      Text(
                                        '${timeFormat.format(trx.createdAt)} • ${trx.paymentMethod} • Kembalian: ${CurrencyFormatter.format(trx.changeAmount)}',
                                        style: const TextStyle(fontSize: 11, color: AppColors.textLight),
                                      ),
                                    ],
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        CurrencyFormatter.format(trx.total),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w900,
                                          color: AppColors.primary,
                                          fontSize: 15,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      const Icon(Icons.chevron_right, color: Colors.grey),
                                    ],
                                  ),
                                  onTap: () {
                                    Navigator.pushNamed(
                                      context,
                                      '/transaction-detail',
                                      arguments: trx,
                                    );
                                  },
                                ),
                              );
                            },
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

}
