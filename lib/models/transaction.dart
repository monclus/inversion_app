class Transaction {
  final int? id;
  final int? entidadId;
  final DateTime fecha;
  final String tipo;
  final String? ticker;
  final String? instrumento;
  final double? volumen;
  final double? precio;
  final double cantidad;
  final String? comentario;

  Transaction({
    this.id,
    this.entidadId,
    required this.fecha,
    required this.tipo,
    this.ticker,
    this.instrumento,
    this.volumen,
    this.precio,
    required this.cantidad,
    this.comentario,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'entidad_id': entidadId,
      'fecha': fecha.toIso8601String(),
      'tipo': tipo,
      'ticker': ticker,
      'instrumento': instrumento,
      'volumen': volumen,
      'precio': precio,
      'cantidad': cantidad,
      'comentario': comentario,
    };
  }

  factory Transaction.fromMap(Map<String, dynamic> map) {
    return Transaction(
      id: map['id'] as int?,
      entidadId: map['entidad_id'] as int?,
      fecha: DateTime.parse(map['fecha'] as String),
      tipo: map['tipo'] as String,
      ticker: map['ticker'] as String?,
      instrumento: map['instrumento'] as String?,
      volumen: map['volumen'] as double?,
      precio: map['precio'] as double?,
      cantidad: (map['cantidad'] as num).toDouble(),
      comentario: map['comentario'] as String?,
    );
  }

  Transaction copyWith({
    int? id,
    int? entidadId,
    DateTime? fecha,
    String? tipo,
    String? ticker,
    String? instrumento,
    double? volumen,
    double? precio,
    double? cantidad,
    String? comentario,
  }) {
    return Transaction(
      id: id ?? this.id,
      entidadId: entidadId ?? this.entidadId,
      fecha: fecha ?? this.fecha,
      tipo: tipo ?? this.tipo,
      ticker: ticker ?? this.ticker,
      instrumento: instrumento ?? this.instrumento,
      volumen: volumen ?? this.volumen,
      precio: precio ?? this.precio,
      cantidad: cantidad ?? this.cantidad,
      comentario: comentario ?? this.comentario,
    );
  }

  @override
  String toString() {
    return 'Transaction(id: $id, fecha: $fecha, tipo: $tipo, ticker: $ticker, cantidad: $cantidad)';
  }
}