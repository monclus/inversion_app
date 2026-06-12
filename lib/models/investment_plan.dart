class InvestmentPlan {
  final int? id;
  final String ticker;
  final double cantidadObjetivo;
  final bool activo;

  InvestmentPlan({
    this.id,
    required this.ticker,
    this.cantidadObjetivo = 0,
    this.activo = true,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'ticker': ticker,
      'cantidad_objetivo': cantidadObjetivo,
      'activo': activo ? 1 : 0,
    };
  }

  factory InvestmentPlan.fromMap(Map<String, dynamic> map) {
    return InvestmentPlan(
      id: map['id'] as int?,
      ticker: map['ticker'] as String,
      cantidadObjetivo: (map['cantidad_objetivo'] as num).toDouble(),
      activo: (map['activo'] as int) == 1,
    );
  }

  InvestmentPlan copyWith({
    int? id,
    String? ticker,
    double? cantidadObjetivo,
    bool? activo,
  }) {
    return InvestmentPlan(
      id: id ?? this.id,
      ticker: ticker ?? this.ticker,
      cantidadObjetivo: cantidadObjetivo ?? this.cantidadObjetivo,
      activo: activo ?? this.activo,
    );
  }
}
