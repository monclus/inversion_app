import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../models/statistics_models.dart';
import '../theme/app_theme.dart';

class DetailChartScreen extends StatelessWidget {
  final String ticker;
  final List<EvolutionPoint> points;
  final double totalCost;
  final double totalMarketValue;
  final double gainLoss;
  final double gainLossPercent;
  final double currentPrice;

  const DetailChartScreen({
    super.key,
    required this.ticker,
    required this.points,
    required this.totalCost,
    required this.totalMarketValue,
    required this.gainLoss,
    required this.gainLossPercent,
    required this.currentPrice,
  });

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(symbol: '€');

    return Scaffold(
      appBar: AppBar(
        title: Text(ticker),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SizedBox(
            height: 400,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: _buildLineChart(),
            ),
          ),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Métricas detalladas',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _DetailRow(
                    label: 'Precio actual',
                    value: currencyFormat.format(currentPrice),
                  ),
                  const Divider(),
                  _DetailRow(
                    label: 'Coste total invertido',
                    value: currencyFormat.format(totalCost),
                  ),
                  const Divider(),
                  _DetailRow(
                    label: 'Valor de mercado',
                    value: currencyFormat.format(totalMarketValue),
                  ),
                  const Divider(),
                  _DetailRow(
                    label: 'Plusvalía',
                    value:
                        '${gainLoss >= 0 ? '+' : ''}${currencyFormat.format(gainLoss)}',
                    valueColor: gainLoss >= 0
                        ? AppColors.success
                        : AppColors.error,
                  ),
                  const Divider(),
                  _DetailRow(
                    label: 'Rentabilidad',
                    value:
                        '${gainLossPercent >= 0 ? '+' : ''}${gainLossPercent.toStringAsFixed(2)}%',
                    valueColor: gainLossPercent >= 0
                        ? AppColors.success
                        : AppColors.error,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLineChart() {
    if (points.isEmpty) return const Center(child: Text('Sin datos'));

    final costValues = points.map((p) => p.cost).toList();
    final marketValues = points.map((p) => p.marketValue).toList();
    final allValues = [...costValues, ...marketValues];
    final minY = allValues.reduce((a, b) => a < b ? a : b);
    final maxY = allValues.reduce((a, b) => a > b ? a : b);
    final range = maxY - minY;
    final adjustedMin = minY - range * 0.1;
    final adjustedMax = maxY + range * 0.1;

    return LineChart(
      LineChartData(
        minX: 0,
        maxX: (points.length - 1).toDouble(),
        minY: adjustedMin,
        maxY: adjustedMax,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: range > 0 ? range / 5 : 1,
        ),
        titlesData: FlTitlesData(
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              getTitlesWidget: (value, meta) {
                final idx = value.toInt();
                if (idx < 0 || idx >= points.length) {
                  return const SizedBox.shrink();
                }
                if (points.length > 10 && idx % (points.length ~/ 5) != 0) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    DateFormat('MM/yy').format(points[idx].date),
                    style: const TextStyle(
                      fontSize: 9,
                      color: AppColors.textSecondary,
                    ),
                  ),
                );
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 44,
              getTitlesWidget: (value, meta) {
                return Text(
                  '€${(value / 1000).toStringAsFixed(0)}k',
                  style: const TextStyle(
                    fontSize: 9,
                    color: AppColors.textSecondary,
                  ),
                );
              },
            ),
          ),
          topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: false),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipItems: (touchedSpots) {
              return touchedSpots.map((spot) {
                final point = points[spot.spotIndex];
                final isCost = spot.barIndex == 0;
                return LineTooltipItem(
                  '${DateFormat('dd/MM/yyyy').format(point.date)}\n'
                  '${isCost ? "Coste" : "Mercado"}: ${NumberFormat.currency(symbol: '€').format(spot.y)}',
                  TextStyle(
                    color: isCost ? AppColors.primary : AppColors.accent,
                    fontSize: 11,
                  ),
                );
              }).toList();
            },
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: costValues
                .asMap()
                .entries
                .map((e) => FlSpot(e.key.toDouble(), e.value))
                .toList(),
            color: AppColors.primary,
            barWidth: 2,
            isCurved: true,
            preventCurveOverShooting: true,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color: AppColors.primary.withAlpha(30),
            ),
          ),
          LineChartBarData(
            spots: marketValues
                .asMap()
                .entries
                .map((e) => FlSpot(e.key.toDouble(), e.value))
                .toList(),
            color: AppColors.accent,
            barWidth: 2,
            isCurved: true,
            preventCurveOverShooting: true,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color: AppColors.accent.withAlpha(30),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _DetailRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: valueColor ?? AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
