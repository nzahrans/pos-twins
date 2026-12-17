import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../utilities/themes.dart';
import '../../utilities/currency_format.dart';
import '../../cubit/dashboard/dashboard_cubit.dart';
import '../../cubit/dashboard/dashboard_state.dart';
import '../../models/product_model.dart';
import 'app_drawer.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    // Refresh dashboard on load
    context.read<DashboardCubit>().loadDashboard();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AppDrawer(currentRoute: '/'),
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.storefront, color: AppColors.primary),
            ),
            const SizedBox(width: 12),
            const Text(
              'posTWINS',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                letterSpacing: 0.5,
              ),
            ),
          ],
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
      body: BlocBuilder<DashboardCubit, DashboardState>(
        builder: (context, state) {
          if (state is DashboardLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is DashboardError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline, size: 64, color: AppColors.error),
                    const SizedBox(height: 16),
                    Text(
                      state.message,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 16),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: () => context.read<DashboardCubit>().loadDashboard(),
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            );
          }

          if (state is DashboardLoaded) {
            return RefreshIndicator(
              onRefresh: () => context.read<DashboardCubit>().loadDashboard(),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Welcome text
                      const Text(
                        'Ringkasan Hari Ini',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Metrics row — wrap on narrow screens so values stay readable
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final bool narrow = constraints.maxWidth < 360;
                          final double gap = narrow ? 8 : 12;
                          final double cardWidth = narrow
                              ? constraints.maxWidth
                              : (constraints.maxWidth - gap * 2) / 3;
                          final cards = [
                            _buildMetricCard(
                              title: 'Pendapatan',
                              value: CurrencyFormatter.format(state.todayRevenue),
                              icon: Icons.monetization_on,
                              color: AppColors.primary,
                              width: cardWidth,
                            ),
                            _buildMetricCard(
                              title: 'Laba Bersih',
                              value: CurrencyFormatter.format(state.todayProfit),
                              icon: Icons.trending_up,
                              color: AppColors.green,
                              width: cardWidth,
                            ),
                            _buildMetricCard(
                              title: 'Transaksi',
                              value: '${state.todayTrxCount}',
                              icon: Icons.receipt_long,
                              color: AppColors.accent,
                              width: cardWidth,
                            ),
                          ];
                          if (narrow) {
                            return Column(
                              children: [
                                for (int i = 0; i < cards.length; i++) ...[
                                  if (i > 0) SizedBox(height: gap),
                                  cards[i],
                                ],
                              ],
                            );
                          }
                          return Row(
                            children: [
                              cards[0],
                              SizedBox(width: gap),
                              cards[1],
                              SizedBox(width: gap),
                              cards[2],
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 24),

                      // Trend Chart Section
                      Card(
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
                                'Tren Penjualan 7 Hari Terakhir',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textDark,
                                ),
                              ),
                              const SizedBox(height: 24),
                              SizedBox(
                                height: 200,
                                child: state.weeklySalesTrend.isEmpty
                                    ? const Center(
                                        child: Text(
                                          'Belum ada data penjualan 7 hari terakhir',
                                          style: TextStyle(color: Colors.grey),
                                        ),
                                      )
                                    : LineChart(
                                        _getChartData(state.weeklySalesTrend),
                                      ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Stock alert summary cards
                      if (state.lowStockProducts.isNotEmpty ||
                          state.outOfStockProducts.isNotEmpty) ...[
                        const Text(
                          'Peringatan Stok',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _buildStockAlertSummary(
                          title: 'Stok Menipis',
                          count: state.lowStockProducts.length,
                          color: Colors.orange,
                          icon: Icons.warning_amber_rounded,
                          onTap: state.lowStockProducts.isEmpty
                              ? null
                              : () => _showStockAlertDetail(
                                    context,
                                    title: 'Stok Menipis',
                                    products: state.lowStockProducts,
                                    isOutOfStock: false,
                                  ),
                        ),
                        const SizedBox(height: 10),
                        _buildStockAlertSummary(
                          title: 'Stok Habis',
                          count: state.outOfStockProducts.length,
                          color: AppColors.error,
                          icon: Icons.remove_shopping_cart_outlined,
                          onTap: state.outOfStockProducts.isEmpty
                              ? null
                              : () => _showStockAlertDetail(
                                    context,
                                    title: 'Stok Habis',
                                    products: state.outOfStockProducts,
                                    isOutOfStock: true,
                                  ),
                        ),
                        const SizedBox(height: 24),
                      ],
                    ],
                  ),
                ),
              ),
            );
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }

  Widget _buildStockAlertSummary({
    required String title,
    required int count,
    required Color color,
    required IconData icon,
    VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: color.withOpacity(0.08),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withOpacity(0.25)),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: color.withOpacity(0.15),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: title,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: color,
                          ),
                        ),
                        TextSpan(
                          text: '  ·  $count produk',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textDark,
                          ),
                        ),
                      ],
                    ),
                    maxLines: 1,
                    softWrap: false,
                  ),
                ),
              ),
              if (onTap != null) ...[
                const SizedBox(width: 4),
                Icon(Icons.chevron_right, color: color, size: 22),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showStockAlertDetail(
    BuildContext context, {
    required String title,
    required List<ProductModel> products,
    required bool isOutOfStock,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.55,
          minChildSize: 0.35,
          maxChildSize: 0.9,
          builder: (_, scrollController) {
            return Column(
              children: [
                const SizedBox(height: 8),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '$title (${products.length})',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.pop(ctx);
                          Navigator.pushNamed(context, '/stock');
                        },
                        child: const Text('Ke Stok'),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView.separated(
                    controller: scrollController,
                    itemCount: products.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, index) {
                      final product = products[index];
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: (isOutOfStock ? AppColors.error : Colors.orange)
                              .withOpacity(0.12),
                          child: Icon(
                            isOutOfStock ? Icons.block : Icons.warning_amber_rounded,
                            color: isOutOfStock ? AppColors.error : Colors.orange,
                          ),
                        ),
                        title: Text(
                          product.name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          isOutOfStock
                              ? 'Stok habis'
                              : 'Sisa ${product.stock} ${product.baseUnit} (alert ≤ ${product.alertStock})',
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required double width,
  }) {
    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textLight,
                  ),
                  maxLines: 2,
                  softWrap: true,
                ),
              ),
              const SizedBox(width: 4),
              Icon(icon, color: color, size: 20),
            ],
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.textDark,
              ),
              maxLines: 1,
              softWrap: false,
            ),
          ),
        ],
      ),
    );
  }


  LineChartData _getChartData(List<Map<String, dynamic>> trend) {
    List<FlSpot> spots = [];
    double maxVal = 100000;

    for (int i = 0; i < trend.length; i++) {
      final double sales = (trend[i]['total_sales'] as num).toDouble();
      if (sales > maxVal) maxVal = sales;
      spots.add(FlSpot(i.toDouble(), sales));
    }

    return LineChartData(
      gridData: const FlGridData(show: false),
      titlesData: FlTitlesData(
        show: true,
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            getTitlesWidget: (value, meta) {
              int index = value.toInt();
              if (index < 0 || index >= trend.length) return const SizedBox.shrink();
              final String fullDate = trend[index]['date'];
              final String shortDate = fullDate.substring(8); // Show only DD
              return Text(shortDate, style: const TextStyle(fontSize: 10, color: Colors.grey));
            },
            reservedSize: 22,
          ),
        ),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            getTitlesWidget: (value, meta) {
              if (value == 0) return const Text('0');
              if (value >= 1000000) {
                return Text('${(value / 1000000).toStringAsFixed(1)}M');
              } else if (value >= 1000) {
                return Text('${value ~/ 1000}k');
              }
              return Text(value.toStringAsFixed(0));
            },
            reservedSize: 36,
          ),
        ),
      ),
      borderData: FlBorderData(show: false),
      minX: 0,
      maxX: (trend.length - 1).toDouble(),
      minY: 0,
      maxY: maxVal * 1.2,
      lineBarsData: [
        LineChartBarData(
          spots: spots,
          isCurved: true,
          color: AppColors.primary,
          barWidth: 4,
          isStrokeCapRound: true,
          dotData: const FlDotData(show: true),
          belowBarData: BarAreaData(
            show: true,
            color: AppColors.primary.withOpacity(0.15),
          ),
        ),
      ],
    );
  }
}
