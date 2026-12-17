import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'utilities/themes.dart';
import 'cubit/product/product_cubit.dart';
import 'cubit/cashier/cashier_cubit.dart';
import 'cubit/dashboard/dashboard_cubit.dart';
import 'cubit/report/report_cubit.dart';
import 'cubit/operational_cost/operational_cost_cubit.dart';
import 'containers/dashboard/dashboard_screen.dart';
import 'containers/cashier/cashier_screen.dart';
import 'containers/cashier/checkout_screen.dart';
import 'containers/stock/stock_screen.dart';
import 'containers/stock/product_form_screen.dart';
import 'containers/report/report_screen.dart';
import 'containers/operational_cost/operational_cost_screen.dart';
import 'containers/transaction_history/transaction_history_screen.dart';
import 'containers/transaction_history/transaction_detail_screen.dart';
import 'containers/setting/setting_screen.dart';
import 'cubit/settings/settings_cubit.dart';
import 'cubit/pending/pending_cubit.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<ProductCubit>(
          create: (context) => ProductCubit()..loadProducts(),
        ),
        BlocProvider<CashierCubit>(
          create: (context) => CashierCubit(),
        ),
        BlocProvider<DashboardCubit>(
          create: (context) => DashboardCubit()..loadDashboard(),
        ),
        BlocProvider<ReportCubit>(
          create: (context) => ReportCubit()..loadReports(),
        ),
        BlocProvider<SettingsCubit>(
          create: (context) => SettingsCubit()..loadSettings(),
        ),
        BlocProvider<PendingCubit>(
          create: (context) => PendingCubit()..loadPendingTransactions(),
        ),
        BlocProvider<OperationalCostCubit>(
          create: (context) => OperationalCostCubit(),
        ),
      ],
      child: MaterialApp(
        title: 'posTWINS',
        theme: AppTheme.lightTheme,
        debugShowCheckedModeBanner: false,
        initialRoute: '/',
        routes: {
          '/': (context) => const DashboardScreen(),
          '/cashier': (context) => const CashierScreen(),
          '/checkout': (context) => const CheckoutScreen(),
          '/transactions': (context) => const TransactionHistoryScreen(),
          '/transaction-detail': (context) => const TransactionDetailScreen(),
          '/stock': (context) => const StockScreen(),
          '/product-form': (context) => const ProductFormScreen(),
          '/report': (context) => const ReportScreen(),
          '/operational-costs': (context) => const OperationalCostScreen(),
          '/settings': (context) => const SettingScreen(),
        },
      ),
    );
  }
}
