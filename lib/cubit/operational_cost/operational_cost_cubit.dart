import 'package:flutter_bloc/flutter_bloc.dart';
import '../../services/operational_costs_provider.dart';
import 'operational_cost_state.dart';

class OperationalCostCubit extends Cubit<OperationalCostState> {
  OperationalCostCubit() : super(OperationalCostInitial());

  Future<void> load() async {
    emit(OperationalCostLoading());
    try {
      final data = await OperationalCostsProvider.getAll();
      if (data == null) {
        emit(OperationalCostError('Gagal memuat biaya operasional'));
        return;
      }
      emit(OperationalCostLoaded(
        fixed: List<Map<String, dynamic>>.from(data['fixed'] ?? []),
        entries: List<Map<String, dynamic>>.from(data['entries'] ?? []),
      ));
    } catch (e) {
      emit(OperationalCostError(e.toString()));
    }
  }

  Future<void> addFixed(String name, double amount, {int billingDay = 1}) async {
    final ok = await OperationalCostsProvider.insertFixed(
      name: name,
      amount: amount,
      billingDay: billingDay,
    );
    if (!ok) {
      emit(OperationalCostError('Gagal menambah biaya tetap'));
      return;
    }
    await load();
  }

  Future<void> updateFixed(
    int id,
    String name,
    double amount,
    bool isActive, {
    int billingDay = 1,
  }) async {
    final ok = await OperationalCostsProvider.updateFixed(
      id: id,
      name: name,
      amount: amount,
      billingDay: billingDay,
      isActive: isActive,
    );
    if (!ok) {
      emit(OperationalCostError('Gagal memperbarui biaya tetap'));
      return;
    }
    await load();
  }

  Future<void> removeFixed(int id) async {
    final ok = await OperationalCostsProvider.deleteFixed(id);
    if (!ok) {
      emit(OperationalCostError('Gagal menghapus biaya tetap'));
      return;
    }
    await load();
  }

  Future<void> addEntry(String name, double amount, String expenseDate, {String? notes}) async {
    final ok = await OperationalCostsProvider.insertEntry(
      name: name,
      amount: amount,
      expenseDate: expenseDate,
      notes: notes,
    );
    if (!ok) {
      emit(OperationalCostError('Gagal menambah pengeluaran'));
      return;
    }
    await load();
  }

  Future<void> updateEntry(
    int id,
    String name,
    double amount,
    String expenseDate, {
    String? notes,
  }) async {
    final ok = await OperationalCostsProvider.updateEntry(
      id: id,
      name: name,
      amount: amount,
      expenseDate: expenseDate,
      notes: notes,
    );
    if (!ok) {
      emit(OperationalCostError('Gagal memperbarui pengeluaran'));
      return;
    }
    await load();
  }

  Future<void> removeEntry(int id) async {
    final ok = await OperationalCostsProvider.deleteEntry(id);
    if (!ok) {
      emit(OperationalCostError('Gagal menghapus pengeluaran'));
      return;
    }
    await load();
  }
}
