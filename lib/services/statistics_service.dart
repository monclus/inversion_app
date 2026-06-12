import '../models/position.dart';
import '../models/investment_plan.dart';
import '../models/transaction.dart' as models;
import '../models/statistics_models.dart';
import 'price_service.dart';

class StatisticsService {
  final Future<List<Position>> Function() getPositions;
  final Future<double> Function() getTotalInvertido;
  final Future<List<InvestmentPlan>> Function() getInvestmentPlan;
  final Future<Map<String, double>> Function() getInversionPorMes;
  final Future<Map<String, double>> Function() getDistribucionPorTicker;

  StatisticsService({
    required this.getPositions,
    required this.getTotalInvertido,
    required this.getInvestmentPlan,
    required this.getInversionPorMes,
    required this.getDistribucionPorTicker,
  });

  Future<DashboardStats> getDashboardStats() async {
    final total = await getTotalInvertido();
    final posiciones = await getPositions();
    final distribucion = await getDistribucionPorTicker();

    return DashboardStats(
      totalInvertido: total,
      numeroPosiciones: posiciones.length,
      distribucion: distribucion,
    );
  }

  Future<List<PlanVsReal>> getPlanVsReal() async {
    final posiciones = await getPositions();
    final plan = await getInvestmentPlan();

    final posByTicker = <String, Position>{};
    for (final pos in posiciones) {
      posByTicker[pos.ticker] = pos;
    }

    final planByTicker = <String, InvestmentPlan>{};
    for (final p in plan) {
      planByTicker[p.ticker] = p;
    }

    final allTickers = <String>{...posByTicker.keys, ...planByTicker.keys};

    final result = <PlanVsReal>[];
    for (final ticker in allTickers) {
      final pos = posByTicker[ticker];
      final p = planByTicker[ticker];

      final invertidoReal = pos?.invertidoTotal ?? 0;
      final cantidadObjetivo = p?.cantidadObjetivo ?? 0;
      final progreso = cantidadObjetivo > 0
          ? (invertidoReal / cantidadObjetivo * 100).clamp(0.0, 100.0)
          : 0.0;
      final deficit = (cantidadObjetivo - invertidoReal).clamp(0.0, double.infinity);

      result.add(PlanVsReal(
        ticker: ticker,
        instrumento: pos?.instrumento,
        cantidadObjetivo: cantidadObjetivo,
        invertidoReal: invertidoReal,
        deficit: deficit,
        progreso: progreso,
        tienePlan: p != null,
      ));
    }

    result.sort((a, b) => b.invertidoReal.compareTo(a.invertidoReal));
    return result;
  }

  Future<List<InversionMensual>> getInversionMensual() async {
    final inversionPorMes = await getInversionPorMes();

    final result = <InversionMensual>[];
    final sortedKeys = inversionPorMes.keys.toList()..sort();

    double acumulado = 0;
    for (final mes in sortedKeys) {
      final monto = inversionPorMes[mes] ?? 0;
      acumulado += monto;
      result.add(InversionMensual(
        mes: mes,
        monto: monto,
        acumulado: acumulado,
      ));
    }

    return result;
  }

  Future<List<DistribucionActivo>> getDistribucion() async {
    final distribucion = await getDistribucionPorTicker();
    final total = distribucion.values.fold(0.0, (sum, v) => sum + v);

    final result = <DistribucionActivo>[];
    final sortedEntries = distribucion.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    for (final entry in sortedEntries) {
      result.add(DistribucionActivo(
        ticker: entry.key,
        valor: entry.value,
        porcentaje: total > 0 ? (entry.value / total * 100) : 0,
      ));
    }

    return result;
  }

  Future<List<ActivoComparativo>> getComparativoActivos() async {
    final posiciones = await getPositions();
    final plan = await getInvestmentPlan();

    final planData = <String, Map<String, dynamic>>{};
    for (final p in plan) {
      planData[p.ticker] = {
        'cantidadObjetivo': p.cantidadObjetivo,
      };
    }

    final result = <ActivoComparativo>[];
    for (final pos in posiciones) {
      result.add(ActivoComparativo(
        ticker: pos.ticker,
        instrumento: pos.instrumento,
        valorEstimado: pos.valorActual,
        invertido: pos.invertidoTotal,
        cantidadObjetivo: planData[pos.ticker]?['cantidadObjetivo'] as double? ?? 0,
      ));
    }

    result.sort((a, b) => b.valorEstimado.compareTo(a.valorEstimado));

    return result;
  }

  Future<TickerEvolution> getTickerEvolution({
    required String ticker,
    required List<models.Transaction> transactions,
    PriceService? priceService,
  }) async {
    final tickerTx = transactions
        .where((t) =>
            t.ticker?.toUpperCase() == ticker.toUpperCase() &&
            _isBuy(t.tipo) &&
            t.volumen != null &&
            t.precio != null)
        .toList()
      ..sort((a, b) => a.fecha.compareTo(b.fecha));

    if (tickerTx.isEmpty) {
      return TickerEvolution(
        ticker: ticker,
        points: [],
        currentPrice: 0,
        totalCost: 0,
        totalMarketValue: 0,
        gainLoss: 0,
        gainLossPercent: 0,
      );
    }

    final instrumento = tickerTx.first.instrumento;
    final points = <EvolutionPoint>[];
    double volumeSum = 0;
    double costSum = 0;
    double finalAvgCost = 0;

    for (final tx in tickerTx) {
      final v = tx.volumen!;
      final p = tx.precio!;
      volumeSum += v;
      costSum += v * p;
      finalAvgCost = volumeSum > 0 ? costSum / volumeSum : 0;
      points.add(EvolutionPoint(
        date: tx.fecha,
        cost: costSum,
        marketValue: volumeSum * finalAvgCost,
      ));
    }

    double currentPrice = finalAvgCost;
    if (priceService != null) {
      final livePrice = await priceService.fetchCurrentPrice(ticker);
      if (livePrice != null) {
        currentPrice = livePrice;
      }
    }

    final totalMarketValue = volumeSum * currentPrice;
    final gainLoss = totalMarketValue - costSum;
    final gainLossPercent = costSum > 0 ? (gainLoss / costSum * 100) : 0.0;

    return TickerEvolution(
      ticker: ticker,
      instrumento: instrumento,
      points: points,
      currentPrice: currentPrice,
      totalCost: costSum,
      totalMarketValue: totalMarketValue,
      gainLoss: gainLoss,
      gainLossPercent: gainLossPercent,
    );
  }

  Future<CombinedEvolution> getCombinedEvolution({
    required List<models.Transaction> transactions,
    PriceService? priceService,
  }) async {
    final tickers = transactions
        .where((t) => _isBuy(t.tipo) && t.ticker != null && t.ticker!.isNotEmpty)
        .map((t) => t.ticker!)
        .toSet()
        .toList();

    final allPoints = <EvolutionPoint>[];
    double totalCost = 0;
    double totalMarketValue = 0;

    for (final ticker in tickers) {
      final evolution = await getTickerEvolution(
        ticker: ticker,
        transactions: transactions,
        priceService: priceService,
      );

      for (int i = 0; i < evolution.points.length; i++) {
        if (i < allPoints.length) {
          allPoints[i] = EvolutionPoint(
            date: allPoints[i].date,
            cost: allPoints[i].cost + evolution.points[i].cost,
            marketValue:
                allPoints[i].marketValue + evolution.points[i].marketValue,
          );
        } else {
          allPoints.add(evolution.points[i]);
        }
      }

      totalCost += evolution.totalCost;
      totalMarketValue += evolution.totalMarketValue;
    }

    final gainLoss = totalMarketValue - totalCost;
    final gainLossPercent = totalCost > 0 ? (gainLoss / totalCost * 100) : 0.0;

    return CombinedEvolution(
      points: allPoints,
      totalCost: totalCost,
      totalMarketValue: totalMarketValue,
      gainLoss: gainLoss,
      gainLossPercent: gainLossPercent,
    );
  }

  Future<DashboardData> getDashboardData({
    required List<models.Transaction> transactions,
    PriceService? priceService,
  }) async {
    final tickers = transactions
        .where((t) => _isBuy(t.tipo) && t.ticker != null && t.ticker!.isNotEmpty)
        .map((t) => t.ticker!)
        .toSet()
        .toList();

    double totalCost = 0;
    double totalMarketValue = 0;
    final topPosiciones = <PosicionResumen>[];

    for (final ticker in tickers) {
      final evolution = await getTickerEvolution(
        ticker: ticker,
        transactions: transactions,
        priceService: priceService,
      );

      totalCost += evolution.totalCost;
      totalMarketValue += evolution.totalMarketValue;

      if (evolution.totalCost > 0) {
        topPosiciones.add(PosicionResumen(
          ticker: evolution.ticker,
          instrumento: evolution.instrumento,
          invertido: evolution.totalCost,
          valorEstimado: evolution.totalMarketValue,
          plusvalia: evolution.gainLoss,
          plusvaliaPercent: evolution.gainLossPercent,
        ));
      }
    }

    topPosiciones.sort((a, b) => b.valorEstimado.compareTo(a.valorEstimado));

    final plusvalia = totalMarketValue - totalCost;
    final plusvaliaPercent = totalCost > 0 ? (plusvalia / totalCost * 100) : 0.0;

    return DashboardData(
      valorTotalEstimado: totalMarketValue,
      costeTotalInvertido: totalCost,
      plusvalia: plusvalia,
      plusvaliaPercent: plusvaliaPercent,
      numeroPosiciones: tickers.length,
      topPosiciones: topPosiciones,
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

class DashboardStats {
  final double totalInvertido;
  final int numeroPosiciones;
  final Map<String, double> distribucion;

  DashboardStats({
    required this.totalInvertido,
    required this.numeroPosiciones,
    required this.distribucion,
  });
}

class PlanVsReal {
  final String ticker;
  final String? instrumento;
  final double cantidadObjetivo;
  final double invertidoReal;
  final double deficit;
  final double progreso;
  final bool tienePlan;

  PlanVsReal({
    required this.ticker,
    this.instrumento,
    required this.cantidadObjetivo,
    required this.invertidoReal,
    required this.deficit,
    required this.progreso,
    required this.tienePlan,
  });
}

class InversionMensual {
  final String mes;
  final double monto;
  final double acumulado;

  InversionMensual({
    required this.mes,
    required this.monto,
    required this.acumulado,
  });
}

class DistribucionActivo {
  final String ticker;
  final double valor;
  final double porcentaje;

  DistribucionActivo({
    required this.ticker,
    required this.valor,
    required this.porcentaje,
  });
}

class ActivoComparativo {
  final String ticker;
  final String? instrumento;
  final double valorEstimado;
  final double invertido;
  final double cantidadObjetivo;

  ActivoComparativo({
    required this.ticker,
    this.instrumento,
    required this.valorEstimado,
    required this.invertido,
    required this.cantidadObjetivo,
  });
}
