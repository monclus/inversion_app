class EvolutionPoint {
  final DateTime date;
  final double cost;
  final double marketValue;

  EvolutionPoint({
    required this.date,
    required this.cost,
    required this.marketValue,
  });
}

class TickerEvolution {
  final String ticker;
  final String? instrumento;
  final List<EvolutionPoint> points;
  final double currentPrice;
  final double totalCost;
  final double totalMarketValue;
  final double gainLoss;
  final double gainLossPercent;

  TickerEvolution({
    required this.ticker,
    this.instrumento,
    required this.points,
    required this.currentPrice,
    required this.totalCost,
    required this.totalMarketValue,
    required this.gainLoss,
    required this.gainLossPercent,
  });
}

class CombinedEvolution {
  final List<EvolutionPoint> points;
  final double totalCost;
  final double totalMarketValue;
  final double gainLoss;
  final double gainLossPercent;

  CombinedEvolution({
    required this.points,
    required this.totalCost,
    required this.totalMarketValue,
    required this.gainLoss,
    required this.gainLossPercent,
  });
}

class DashboardData {
  final double valorTotalEstimado;
  final double costeTotalInvertido;
  final double plusvalia;
  final double plusvaliaPercent;
  final int numeroPosiciones;
  final List<PosicionResumen> topPosiciones;

  DashboardData({
    required this.valorTotalEstimado,
    required this.costeTotalInvertido,
    required this.plusvalia,
    required this.plusvaliaPercent,
    required this.numeroPosiciones,
    required this.topPosiciones,
  });
}

class PosicionResumen {
  final String ticker;
  final String? instrumento;
  final double invertido;
  final double valorEstimado;
  final double plusvalia;
  final double plusvaliaPercent;

  PosicionResumen({
    required this.ticker,
    this.instrumento,
    required this.invertido,
    required this.valorEstimado,
    required this.plusvalia,
    required this.plusvaliaPercent,
  });
}
