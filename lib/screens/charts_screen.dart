import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../services/app_state.dart';
import '../models/statistics_models.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'detail_chart_screen.dart';

class ChartsScreen extends StatefulWidget {
  const ChartsScreen({super.key});

  @override
  State<ChartsScreen> createState() => _ChartsScreenState();
}

class _ChartsScreenState extends State<ChartsScreen> {
  String? _selectedTicker;

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(symbol: '€');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Gráficos'),
        actions: [
          if (_selectedTicker != null)
            IconButton(
              icon: const Icon(Icons.close),
              tooltip: 'Ver combinado',
              onPressed: () => setState(() => _selectedTicker = null),
            ),
        ],
      ),
      body: Consumer<AppState>(
        builder: (context, appState, child) {
          if (appState.isLoading) {
            return const LoadingWidget(message: 'Cargando...');
          }

          if (appState.transactions.isEmpty) {
            return const EmptyStateWidget(
              icon: Icons.show_chart,
              title: 'Sin datos',
              subtitle: 'Importa un Excel para ver los gráficos',
            );
          }

          final tickers = appState.transactions
              .where((t) =>
                  _isBuy(t.tipo) &&
                  t.ticker != null &&
                  t.ticker!.isNotEmpty)
              .map((t) => t.ticker!)
              .toSet()
              .toList()
            ..sort();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _selectedTicker,
                        decoration: const InputDecoration(
                          labelText: 'Activo',
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                        ),
                        isExpanded: true,
                        items: [
                          const DropdownMenuItem(
                            value: null,
                            child: Text('📊 Combinado'),
                          ),
                          ...tickers.map((t) => DropdownMenuItem(
                                value: t,
                                child: Text(t),
                              )),
                        ],
                        onChanged: (v) {
                          setState(() => _selectedTicker = v);
                        },
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _selectedTicker == null
                    ? _CombinedChart(
                        tickers: tickers,
                        appState: appState,
                        currencyFormat: currencyFormat,
                      )
                    : _TickerChart(
                        ticker: _selectedTicker!,
                        allTickers: tickers,
                        appState: appState,
                        currencyFormat: currencyFormat,
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  bool _isBuy(String tipo) {
    final lower = tipo.toLowerCase();
    return lower.contains('stock') ||
        lower.contains('purchase') ||
        lower.contains('buy') ||
        lower == 'compra';
  }
}

class _CombinedChart extends StatelessWidget {
  final List<String> tickers;
  final AppState appState;
  final NumberFormat currencyFormat;

  const _CombinedChart({
    required this.tickers,
    required this.appState,
    required this.currencyFormat,
  });

  @override
  Widget build(BuildContext context) {
    if (tickers.isEmpty) {
      return const Center(child: Text('No hay activos'));
    }

    return FutureBuilder<CombinedEvolution>(
      future: appState.statistics.getCombinedEvolution(
        transactions: appState.transactions,
        priceService: appState.priceService,
      ),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingWidget(message: 'Cargando gráfico...');
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        final data = snapshot.data;
        if (data == null || data.points.isEmpty) {
          return const Center(child: Text('Sin datos para el gráfico'));
        }

        return _EvolutionLayout(
          title: 'Combinado',
          points: data.points,
          totalCost: data.totalCost,
          totalMarketValue: data.totalMarketValue,
          gainLoss: data.gainLoss,
          gainLossPercent: data.gainLossPercent,
          currencyFormat: currencyFormat,
          onTap: () {},
        );
      },
    );
  }
}

class _TickerChart extends StatelessWidget {
  final String ticker;
  final List<String> allTickers;
  final AppState appState;
  final NumberFormat currencyFormat;

  const _TickerChart({
    required this.ticker,
    required this.allTickers,
    required this.appState,
    required this.currencyFormat,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<TickerEvolution>(
      future: appState.statistics.getTickerEvolution(
        ticker: ticker,
        transactions: appState.transactions,
        priceService: appState.priceService,
      ),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingWidget(message: 'Cargando...');
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        final data = snapshot.data;
        if (data == null || data.points.isEmpty) {
          return Center(child: Text('Sin datos para $ticker'));
        }

        return _EvolutionLayout(
          title: ticker,
          points: data.points,
          totalCost: data.totalCost,
          totalMarketValue: data.totalMarketValue,
          gainLoss: data.gainLoss,
          gainLossPercent: data.gainLossPercent,
          currencyFormat: currencyFormat,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => DetailChartScreen(
                  ticker: ticker,
                  points: data.points,
                  totalCost: data.totalCost,
                  totalMarketValue: data.totalMarketValue,
                  gainLoss: data.gainLoss,
                  gainLossPercent: data.gainLossPercent,
                  currentPrice: data.currentPrice,
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _EvolutionLayout extends StatelessWidget {
  final String title;
  final List<EvolutionPoint> points;
  final double totalCost;
  final double totalMarketValue;
  final double gainLoss;
  final double gainLossPercent;
  final NumberFormat currencyFormat;
  final VoidCallback onTap;

  const _EvolutionLayout({
    required this.title,
    required this.points,
    required this.totalCost,
    required this.totalMarketValue,
    required this.gainLoss,
    required this.gainLossPercent,
    required this.currencyFormat,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        GestureDetector(
          onTap: onTap,
          child: AnimatedCard(
            index: 0,
            child: SizedBox(
              height: 300,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: _EvolutionLineChart(points: points),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        AnimatedCard(
          index: 1,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                _MetricRow(
                  label: 'Coste total',
                  value: currencyFormat.format(totalCost),
                ),
                const SizedBox(height: 8),
                _MetricRow(
                  label: 'Valor de mercado',
                  value: currencyFormat.format(totalMarketValue),
                ),
                const SizedBox(height: 8),
                _MetricRow(
                  label: 'Plusvalía',
                  value:
                      '${gainLoss >= 0 ? '+' : ''}${currencyFormat.format(gainLoss)}',
                  valueColor: gainLoss >= 0 ? AppColors.success : AppColors.error,
                ),
                const SizedBox(height: 8),
                _MetricRow(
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
    );
  }
}

class _EvolutionLineChart extends StatelessWidget {
  final List<EvolutionPoint> points;

  const _EvolutionLineChart({required this.points});

  @override
  Widget build(BuildContext context) {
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

class _MetricRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _MetricRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: AppColors.textSecondary)),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: valueColor ?? AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
