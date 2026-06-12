import 'dart:io';
import 'package:excel/excel.dart';
import '../models/transaction.dart';

class ExcelParserService {
  static final ExcelParserService _instance = ExcelParserService._internal();
  factory ExcelParserService() => _instance;
  ExcelParserService._internal();

  static final RegExp _buyRegex = RegExp(
    r'(?:OPEN\s+)?(?:BUY|PURCHASE)\s+([\d\s.,]+?)(?:\s*/\s*[\d\s.,]+)?\s*@\s*([\d.,]+)',
    caseSensitive: false,
  );

  static final Set<String> _purchaseTypes = {
    'stock purchase', 'buy', 'compra',
  };

  Future<List<Transaction>> parseExcelFile(String filePath) async {
    final file = File(filePath);
    final bytes = file.readAsBytesSync();
    final excel = Excel.decodeBytes(bytes);

    final transactions = <Transaction>[];

    String? cashOpsSheetName;
    for (final sheetName in excel.tables.keys) {
      if (sheetName.toLowerCase().contains('cash operations')) {
        cashOpsSheetName = sheetName;
        break;
      }
    }

    cashOpsSheetName ??= excel.tables.keys.first;

    final sheet = excel.tables[cashOpsSheetName];
    if (sheet == null) {
      throw Exception('No se encontró la hoja del Excel');
    }

    int headerRowIndex = -1;
    final headers = <String, int>{};

    for (int i = 0; i < sheet.maxRows && i < 30; i++) {
      final row = sheet.row(i);
      for (int j = 0; j < row.length; j++) {
        final cellValue = _getCellValue(row, j)?.toString().toLowerCase().trim() ?? '';
        if (cellValue == 'type') {
          headerRowIndex = i;
          break;
        }
      }
      if (headerRowIndex >= 0) break;
    }

    if (headerRowIndex == -1) {
      throw Exception('No se encontró la fila de encabezados (columna "Type")');
    }

    final headerRow = sheet.row(headerRowIndex);
    for (int j = 0; j < headerRow.length; j++) {
      final headerName = _getCellValue(headerRow, j)?.toString().toLowerCase().trim() ?? '';
      if (headerName.isNotEmpty) {
        headers[headerName] = j;
      }
    }

    if (!headers.containsKey('type') || !headers.containsKey('time')) {
      throw Exception('Faltan columnas requeridas: "Type" y "Time"');
    }

    final typeCol = headers['type']!;
    final tickerCol = headers['ticker'] ?? headers['product'] ?? headers['symbol'];
    final instrumentCol = headers['instrument'] ?? headers['description'] ?? headers['name'];
    final timeCol = headers['time']!;
    final amountCol = headers['amount'] ?? headers['total'];
    final commentCol = headers['comment'] ?? headers['notes'] ?? headers['remarks'];
    final volumeCol = headers['volume'] ?? headers['shares'] ?? headers['qty'];
    final openPriceCol = headers['open price'] ?? headers['price'] ?? headers['rate'];

    int totalRowIndex = -1;
    for (int i = headerRowIndex + 1; i < sheet.maxRows; i++) {
      final cell = _getCellValue(sheet.row(i), typeCol)?.toString().toLowerCase().trim();
      if (cell == 'total') {
        totalRowIndex = i;
        break;
      }
    }

    final endRow = totalRowIndex > 0 ? totalRowIndex : sheet.maxRows;

    for (int i = headerRowIndex + 1; i < endRow; i++) {
      final row = sheet.row(i);

      final type = _getCellValue(row, typeCol)?.toString().trim() ?? '';
      if (type.isEmpty) continue;

      final typeLower = type.toLowerCase().trim();

      final isRelevantType = _purchaseTypes.contains(typeLower) ||
          (typeLower.contains('stock') && typeLower.contains('purchase')) ||
          typeLower.contains('buy');

      if (!isRelevantType) continue;

      DateTime? fecha;
      final timeCell = _getCellValue(row, timeCol);
      if (timeCell != null) {
        fecha = _parseTimeCell(timeCell);
      }

      if (fecha == null) continue;

      String? ticker;
      if (tickerCol != null) {
        final tickerVal = _getCellValue(row, tickerCol);
        ticker = tickerVal?.toString().trim();
        if (ticker != null && ticker.isEmpty) ticker = null;
      }

      String? instrumento;
      if (instrumentCol != null) {
        final instrumentVal = _getCellValue(row, instrumentCol);
        instrumento = instrumentVal?.toString().trim();
        if (instrumento != null && instrumento.isEmpty) instrumento = null;
      }

      double cantidad = 0;
      if (amountCol != null) {
        final amountVal = _getCellValue(row, amountCol);
        cantidad = _parseNumber(amountVal);
      }

      String? comentario;
      if (commentCol != null) {
        final commentVal = _getCellValue(row, commentCol);
        comentario = commentVal?.toString().trim();
      }

      double? volumen;
      double? precio;

      if (volumeCol != null) {
        final volVal = _getCellValue(row, volumeCol);
        volumen = _parseNumber(volVal);
      }
      if (openPriceCol != null) {
        final priceVal = _getCellValue(row, openPriceCol);
        precio = _parseNumber(priceVal);
      }

      if ((volumen == null || precio == null) && comentario != null) {
        final match = _buyRegex.firstMatch(comentario);
        if (match != null) {
          volumen ??= _parseNumber(match.group(1)!);
          precio ??= _parseNumber(match.group(2)!);
        }
      }

      transactions.add(Transaction(
        fecha: fecha,
        tipo: type,
        ticker: ticker,
        instrumento: instrumento,
        volumen: volumen,
        precio: precio,
        cantidad: cantidad,
        comentario: comentario,
      ));
    }

    return transactions;
  }

  dynamic _getCellValue(dynamic row, int index) {
    if (row == null) return null;
    try {
      final cells = row.toList();
      if (index >= cells.length) return null;
      final cell = cells[index];
      if (cell == null) return null;
      return cell.value;
    } catch (_) {
      return null;
    }
  }

  DateTime? _parseTimeCell(dynamic value) {
    if (value == null) return null;

    if (value is DateTime) return value;

    if (value is DateCellValue) {
      try {
        return value.asDateTimeLocal();
      } catch (_) {
        return null;
      }
    }

    if (value is DateTimeCellValue) {
      try {
        return value.asDateTimeLocal();
      } catch (_) {
        return null;
      }
    }

    final str = value.toString().trim();
    if (str.isEmpty) return null;

    try {
      return DateTime.parse(str);
    } catch (_) {}

    try {
      final regex = RegExp(r'^(\d{4})-(\d{2})-(\d{2})(?:\s+(\d{2}):(\d{2}):(\d{2}))?');
      final match = regex.firstMatch(str);
      if (match != null) {
        return DateTime(
          int.parse(match.group(1)!),
          int.parse(match.group(2)!),
          int.parse(match.group(3)!),
          match.group(4) != null ? int.parse(match.group(4)!) : 0,
          match.group(5) != null ? int.parse(match.group(5)!) : 0,
          match.group(6) != null ? int.parse(match.group(6)!) : 0,
        );
      }
    } catch (_) {}

    try {
      final parts = str.split('/');
      if (parts.length == 3) {
        final day = int.tryParse(parts[0]);
        final month = int.tryParse(parts[1]);
        final year = int.tryParse(parts[2]);
        if (day != null && month != null && year != null) {
          return DateTime(year, month, day);
        }
      }
    } catch (_) {}

    return null;
  }

  double _parseNumber(dynamic value) {
    if (value == null) return 0;

    if (value is num) return value.toDouble();

    if (value is String) {
      final cleaned = value
          .replaceAll(RegExp(r'[^\d,.\-]'), '')
          .replaceAll(',', '.')
          .trim();
      return double.tryParse(cleaned) ?? 0;
    }

    return 0;
  }
}
