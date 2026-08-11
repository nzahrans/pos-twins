import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'core/theme/app_theme.dart';
import 'logic/product/product_cubit.dart';
import 'logic/cashier/cashier_cubit.dart';
import 'logic/dashboard/dashboard_cubit.dart';
import 'logic/report/report_cubit.dart';
import 'presentation/pages/dashboard_page.dart';
import 'presentation/pages/cashier_page.dart';
import 'presentation/pages/stock_page.dart';
import 'presentation/pages/report_page.dart';
import 'presentation/pages/settings_page.dart';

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
      ],
      child: MaterialApp(
        title: 'posTWINS',
        theme: AppTheme.lightTheme,
        debugShowCheckedModeBanner: false,
        initialRoute: '/',
        routes: {
          '/': (context) => const DashboardPage(),
          '/cashier': (context) => const CashierPage(),
          '/stock': (context) => const StockPage(),
          '/report': (context) => const ReportPage(),
          '/settings': (context) => const SettingsPage(),
        },
      ),
    );
  }
}
