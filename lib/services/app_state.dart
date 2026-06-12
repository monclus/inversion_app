import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path;
import '../models/transaction.dart' as models;
import '../models/position.dart';
import '../models/investment_plan.dart';
import '../services/database_service.dart';
import '../services/excel_parser_service.dart';
import '../services/statistics_service.dart';
import 'price_service.dart';

class AppState extends ChangeNotifier {
  final DatabaseService _database = DatabaseService();
  final ExcelParserService _excelParser = ExcelParserService();
  final PriceService priceService = PriceService();

  static const int maxFileSizeBytes = 50 * 1024 * 1024;

  late final StatisticsService statistics;
  bool _isWeb = false;

  AppState() {
    _isWeb = kIsWeb;
    statistics = StatisticsService(
      getPositions: _database.getPositions,
      getTotalInvertido: _database.getTotalInvertido,
      getInvestmentPlan: _database.getInvestmentPlan,
      getInversionPorMes: _database.getInversionPorMes,
      getDistribucionPorTicker: _database.getDistribucionPorTicker,
    );
  }

  List<models.Transaction> _transactions = [];
  List<Position> _positions = [];
  List<InvestmentPlan> _investmentPlan = [];
  bool _isLoading = false;
  String? _error;
  DateTime? _lastImport;

  List<models.Transaction> get transactions => _transactions;
  List<Position> get positions => _positions;
  List<InvestmentPlan> get investmentPlan => _investmentPlan;
  bool get isLoading => _isLoading;
  String? get error => _error;
  DateTime? get lastImport => _lastImport;

  Future<void> loadData() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    if (_isWeb) {
      _error = 'La base de datos no está disponible en versión web. Usa la aplicación en Windows, macOS o Linux.';
      _isLoading = false;
      notifyListeners();
      return;
    }

    try {
      _transactions = await _database.getAllTransactions();
      _positions = await _database.getPositions();
      _investmentPlan = await _database.getInvestmentPlan();

      final importaciones = await _database.getImportaciones();
      if (importaciones.isNotEmpty) {
        final lastImport = importaciones.first;
        _lastImport = DateTime.tryParse(lastImport['fecha_import'] ?? '');
      }
    } catch (e) {
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<int> importExcel(String filePath, {bool replaceExisting = false}) async {
    if (_isWeb) {
      throw Exception('La base de datos no está disponible en versión web. Usa la aplicación en Windows, macOS o Linux.');
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final extension = path.extension(filePath).toLowerCase();
      if (extension != '.xlsx') {
        throw Exception('El archivo debe ser un Excel (.xlsx)');
      }

      final transactions = await _excelParser.parseExcelFile(filePath);

      if (transactions.isEmpty) {
        throw Exception('No se encontraron transacciones en el archivo');
      }

      int inserted;
      if (replaceExisting) {
        await _database.deleteAllTransactions();
        inserted = await _database.insertTransactions(transactions);
      } else {
        inserted = await _database.insertTransactions(transactions);
      }

      final fileName = path.basename(filePath);
      await _database.insertImportacion(
        entidadId: 1,
        archivo: fileName,
        registros: inserted,
      );

      await loadData();
      return inserted;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> addOrUpdatePlan(InvestmentPlan plan) async {
    try {
      await _database.insertOrUpdatePlan(plan);
      await loadData();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<void> deletePlan(int id) async {
    try {
      await _database.deletePlan(id);
      await loadData();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<void> clearAllData() async {
    _isLoading = true;
    notifyListeners();

    try {
      await _database.deleteAllTransactions();
      await loadData();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }
}