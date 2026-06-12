class Position {
  final String ticker;
  final String? instrumento;
  final double volumenTotal;
  final double precioMedio;
  final double invertidoTotal;
  final int numeroCompras;
  final DateTime? ultimaCompra;

  Position({
    required this.ticker,
    this.instrumento,
    required this.volumenTotal,
    required this.precioMedio,
    required this.invertidoTotal,
    required this.numeroCompras,
    this.ultimaCompra,
  });

  double get valorActual => volumenTotal * precioMedio;

  Map<String, dynamic> toMap() {
    return {
      'ticker': ticker,
      'instrumento': instrumento,
      'volumen_total': volumenTotal,
      'precio_medio': precioMedio,
      'invertido_total': invertidoTotal,
      'numero_compras': numeroCompras,
      'ultima_compra': ultimaCompra?.toIso8601String(),
    };
  }

  factory Position.fromMap(Map<String, dynamic> map) {
    return Position(
      ticker: map['ticker'] as String,
      instrumento: map['instrumento'] as String?,
      volumenTotal: (map['volumen_total'] as num).toDouble(),
      precioMedio: (map['precio_medio'] as num).toDouble(),
      invertidoTotal: (map['invertido_total'] as num).toDouble(),
      numeroCompras: map['numero_compras'] as int,
      ultimaCompra: map['ultima_compra'] != null
          ? DateTime.parse(map['ultima_compra'] as String)
          : null,
    );
  }

  @override
  String toString() {
    return 'Position(ticker: $ticker, volumen: $volumenTotal, invertido: $invertidoTotal)';
  }
}