abstract class OperationalCostState {}

class OperationalCostInitial extends OperationalCostState {}

class OperationalCostLoading extends OperationalCostState {}

class OperationalCostLoaded extends OperationalCostState {
  final List<Map<String, dynamic>> fixed;
  final List<Map<String, dynamic>> entries;

  OperationalCostLoaded({required this.fixed, required this.entries});
}

class OperationalCostError extends OperationalCostState {
  final String message;
  OperationalCostError(this.message);
}
