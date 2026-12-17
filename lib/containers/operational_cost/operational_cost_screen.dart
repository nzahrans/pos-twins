import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../cubit/operational_cost/operational_cost_cubit.dart';
import '../../cubit/operational_cost/operational_cost_state.dart';
import '../../cubit/report/report_cubit.dart';
import '../../utilities/currency_format.dart';
import '../../utilities/themes.dart';
import '../dashboard/app_drawer.dart';

class OperationalCostScreen extends StatefulWidget {
  const OperationalCostScreen({super.key});

  @override
  State<OperationalCostScreen> createState() => _OperationalCostScreenState();
}

class _OperationalCostScreenState extends State<OperationalCostScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    context.read<OperationalCostCubit>().load();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AppDrawer(currentRoute: '/operational-costs'),
      appBar: AppBar(
        title: const Text('Biaya Operasional'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.primary,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textLight,
          tabs: const [
            Tab(text: 'Pengeluaran', icon: Icon(Icons.receipt_long)),
            Tab(text: 'Biaya Tetap', icon: Icon(Icons.calendar_month)),
          ],
        ),
      ),
      body: BlocConsumer<OperationalCostCubit, OperationalCostState>(
        listener: (context, state) {
          if (state is OperationalCostError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message), backgroundColor: AppColors.error),
            );
          }
        },
        builder: (context, state) {
          if (state is OperationalCostLoading || state is OperationalCostInitial) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is OperationalCostError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(state.message),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => context.read<OperationalCostCubit>().load(),
                    child: const Text('Coba Lagi'),
                  ),
                ],
              ),
            );
          }
          if (state is OperationalCostLoaded) {
            return TabBarView(
              controller: _tabController,
              children: [
                _buildEntriesTab(state.entries),
                _buildFixedComingSoon(),
              ],
            );
          }
          return const SizedBox.shrink();
        },
      ),
      floatingActionButton: _tabController.index == 0
          ? FloatingActionButton(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              onPressed: _showEntryForm,
              child: const Icon(Icons.add),
            )
          : null,
    );
  }

  Widget _buildFixedComingSoon() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.construction_outlined, size: 56, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            const Text(
              'Fitur sedang dikembangkan',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Biaya tetap bulanan (listrik, air, sewa) belum bisa dipakai.\nSementara catat pengeluaran manual di tab Pengeluaran.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFixedTab(List<Map<String, dynamic>> items) {
    if (items.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Belum ada biaya tetap.\nContoh: Listrik, Air, Sewa ruko.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, index) {
        final item = items[index];
        final active = item['is_active'] == true;
        final billingDay = (item['billing_day'] as num?)?.toInt() ?? 1;
        return Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: Colors.grey.shade200),
          ),
          child: ListTile(
            title: Text(item['name']?.toString() ?? '-', style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(
              active
                  ? 'Aktif • tiap tanggal $billingDay'
                  : 'Nonaktif • tiap tanggal $billingDay',
              style: TextStyle(color: active ? AppColors.green : Colors.grey),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  CurrencyFormatter.format((item['amount'] as num?)?.toDouble() ?? 0),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                PopupMenuButton<String>(
                  onSelected: (val) {
                    if (val == 'edit') {
                      _showFixedForm(existing: item);
                    } else if (val == 'toggle') {
                      context.read<OperationalCostCubit>().updateFixed(
                            item['id'] as int,
                            item['name']?.toString() ?? '',
                            (item['amount'] as num).toDouble(),
                            !active,
                            billingDay: billingDay,
                          );
                    } else if (val == 'delete') {
                      context.read<OperationalCostCubit>().removeFixed(item['id'] as int);
                    }
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: 'edit', child: Text('Edit')),
                    PopupMenuItem(
                      value: 'toggle',
                      child: Text(active ? 'Nonaktifkan' : 'Aktifkan'),
                    ),
                    const PopupMenuItem(value: 'delete', child: Text('Hapus')),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildEntriesTab(List<Map<String, dynamic>> items) {
    if (items.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Belum ada pengeluaran dadakan.\nContoh: beli plastik, gas, dll.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
        ),
      );
    }

    final dateFmt = DateFormat('dd MMM yyyy');
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, index) {
        final item = items[index];
        DateTime? date;
        try {
          date = DateTime.parse(item['expense_date'].toString());
        } catch (_) {}
        return Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: Colors.grey.shade200),
          ),
          child: ListTile(
            title: Text(item['name']?.toString() ?? '-', style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(
              [
                if (date != null) dateFmt.format(date),
                if ((item['notes']?.toString() ?? '').isNotEmpty) item['notes'].toString(),
              ].join(' • '),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  CurrencyFormatter.format((item['amount'] as num?)?.toDouble() ?? 0),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                PopupMenuButton<String>(
                  onSelected: (val) {
                    if (val == 'edit') {
                      _showEntryForm(existing: item);
                    } else if (val == 'delete') {
                      context.read<OperationalCostCubit>().removeEntry(item['id'] as int);
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit')),
                    PopupMenuItem(value: 'delete', child: Text('Hapus')),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showFixedForm({Map<String, dynamic>? existing}) async {
    final nameCtrl = TextEditingController(text: existing?['name']?.toString() ?? '');
    final amountCtrl = TextEditingController(
      text: existing != null ? ((existing['amount'] as num).toDouble().toStringAsFixed(0)) : '',
    );
    bool isActive = existing == null ? true : existing['is_active'] == true;
    int billingDay = (existing?['billing_day'] as num?)?.toInt() ?? DateTime.now().day;
    if (billingDay < 1) billingDay = 1;
    if (billingDay > 31) billingDay = 31;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setLocal) {
            return AlertDialog(
              title: Text(existing == null ? 'Tambah Biaya Tetap' : 'Edit Biaya Tetap'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nama (mis. Listrik, Air, Sewa)',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: amountCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(labelText: 'Jumlah per bulan (Rp)'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      value: billingDay,
                      decoration: const InputDecoration(
                        labelText: 'Tanggal potong tiap bulan',
                        helperText: 'Contoh: tgl 5 → setiap bulan tgl 5 dipotong penuh',
                      ),
                      items: [
                        for (int d = 1; d <= 31; d++)
                          DropdownMenuItem(value: d, child: Text('Tanggal $d')),
                      ],
                      onChanged: (v) {
                        if (v != null) setLocal(() => billingDay = v);
                      },
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Aktif'),
                      value: isActive,
                      onChanged: (v) => setLocal(() => isActive = v),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
                ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Simpan')),
              ],
            );
          },
        );
      },
    );

    if (saved != true || !mounted) return;
    final name = nameCtrl.text.trim();
    final amount = double.tryParse(amountCtrl.text) ?? 0;
    if (name.isEmpty || amount <= 0) return;

    if (existing == null) {
      await context.read<OperationalCostCubit>().addFixed(name, amount, billingDay: billingDay);
    } else {
      await context.read<OperationalCostCubit>().updateFixed(
            existing['id'] as int,
            name,
            amount,
            isActive,
            billingDay: billingDay,
          );
    }
    if (mounted) context.read<ReportCubit>().loadReports();
  }

  Future<void> _showEntryForm({Map<String, dynamic>? existing}) async {
    final nameCtrl = TextEditingController(text: existing?['name']?.toString() ?? '');
    final amountCtrl = TextEditingController(
      text: existing != null ? ((existing['amount'] as num).toDouble().toStringAsFixed(0)) : '',
    );
    final notesCtrl = TextEditingController(text: existing?['notes']?.toString() ?? '');
    DateTime expenseDate = DateTime.now();
    if (existing?['expense_date'] != null) {
      try {
        expenseDate = DateTime.parse(existing!['expense_date'].toString());
      } catch (_) {}
    }

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setLocal) {
            return AlertDialog(
              title: Text(existing == null ? 'Tambah Pengeluaran' : 'Edit Pengeluaran'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nama (mis. Plastik, Gas)',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: amountCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(labelText: 'Jumlah (Rp)'),
                    ),
                    const SizedBox(height: 12),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Tanggal'),
                      subtitle: Text(DateFormat('dd MMM yyyy').format(expenseDate)),
                      trailing: const Icon(Icons.calendar_today),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: expenseDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2100),
                        );
                        if (picked != null) setLocal(() => expenseDate = picked);
                      },
                    ),
                    TextField(
                      controller: notesCtrl,
                      decoration: const InputDecoration(labelText: 'Catatan (opsional)'),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
                ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Simpan')),
              ],
            );
          },
        );
      },
    );

    if (saved != true || !mounted) return;
    final name = nameCtrl.text.trim();
    final amount = double.tryParse(amountCtrl.text) ?? 0;
    if (name.isEmpty || amount <= 0) return;
    final dateStr = DateFormat('yyyy-MM-dd').format(expenseDate);
    final notes = notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim();

    if (existing == null) {
      await context.read<OperationalCostCubit>().addEntry(name, amount, dateStr, notes: notes);
    } else {
      await context.read<OperationalCostCubit>().updateEntry(
            existing['id'] as int,
            name,
            amount,
            dateStr,
            notes: notes,
          );
    }
    if (mounted) context.read<ReportCubit>().loadReports();
  }
}
