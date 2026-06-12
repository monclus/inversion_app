import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/transaction.dart' as models;
import '../models/position.dart';
import '../models/investment_plan.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final databasesPath = await getDatabasesPath();
    final path = join(databasesPath, 'inversiones.db');

    return await openDatabase(
      path,
      version: 2,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE entidades (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nombre TEXT NOT NULL,
        fecha_import TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE transacciones (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        entidad_id INTEGER,
        fecha TEXT NOT NULL,
        tipo TEXT NOT NULL,
        ticker TEXT,
        instrumento TEXT,
        volumen REAL,
        precio REAL,
        cantidad REAL,
        comentario TEXT,
        UNIQUE(entidad_id, fecha, ticker, cantidad)
      )
    ''');

    await db.execute('''
      CREATE TABLE plan_inversion (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        ticker TEXT UNIQUE NOT NULL,
        cantidad_objetivo REAL DEFAULT 0,
        activo INTEGER DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE importaciones (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        entidad_id INTEGER,
        archivo TEXT,
        fecha_import TEXT,
        registros INTEGER
      )
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE plan_inversion_v2 (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          ticker TEXT UNIQUE NOT NULL,
          cantidad_objetivo REAL DEFAULT 0,
          activo INTEGER DEFAULT 1
        )
      ''');

      final oldPlans = await db.query('plan_inversion', where: 'activo = ?', whereArgs: [1]);
      for (final plan in oldPlans) {
        await db.insert('plan_inversion_v2', {
          'ticker': plan['ticker'],
          'cantidad_objetivo': plan['objetivo_inicial'] ?? 0,
          'activo': plan['activo'] ?? 1,
        });
      }

      await db.execute('DROP TABLE IF EXISTS plan_inversion');
      await db.execute('ALTER TABLE plan_inversion_v2 RENAME TO plan_inversion');
    }
  }

  // ==================== TRANSACCIONES ====================

  Future<int> insertTransaction(models.Transaction t) async {
    final db = await database;
    return await db.insert(
      'transacciones',
      t.toMap()..remove('id'),
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<int> insertTransactions(List<models.Transaction> transactions) async {
    final db = await database;
    int inserted = 0;
    for (final t in transactions) {
      final result = await db.insert(
        'transacciones',
        t.toMap()..remove('id'),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
      if (result > 0) inserted++;
    }
    return inserted;
  }

  Future<List<models.Transaction>> getAllTransactions() async {
    final db = await database;
    final maps = await db.query('transacciones', orderBy: 'fecha DESC');
    return maps.map((map) => models.Transaction.fromMap(map)).toList();
  }

  Future<List<models.Transaction>> getTransactionsByTicker(String ticker) async {
    final db = await database;
    final maps = await db.query(
      'transacciones',
      where: 'ticker = ?',
      whereArgs: [ticker],
      orderBy: 'fecha ASC',
    );
    return maps.map((map) => models.Transaction.fromMap(map)).toList();
  }

  Future<int> deleteAllTransactions() async {
    final db = await database;
    return await db.delete('transacciones');
  }

  // ==================== POSICIONES ====================

  Future<List<Position>> getPositions() async {
    final db = await database;
    final maps = await db.rawQuery('''
      SELECT
        ticker,
        instrumento,
        SUM(volumen) as volumen_total,
        AVG(precio) as precio_medio,
        SUM(ABS(volumen * precio)) as invertido_total,
        COUNT(*) as numero_compras,
        MAX(fecha) as ultima_compra
      FROM transacciones
      WHERE (LOWER(tipo) LIKE '%stock%' OR LOWER(tipo) LIKE '%purchase%' OR LOWER(tipo) LIKE '%buy%' OR LOWER(tipo) = 'compra')
        AND ticker IS NOT NULL AND ticker != ''
      GROUP BY ticker
      ORDER BY invertido_total DESC
    ''');

    final positions = <Position>[];
    for (final map in maps) {
      final ticker = map['ticker'] as String;
      final volumenTotal = (map['volumen_total'] as num?)?.toDouble() ?? 0;
      final invertidoTotal = (map['invertido_total'] as num?)?.toDouble() ?? 0;
      final precioMedio = volumenTotal > 0 ? invertidoTotal / volumenTotal : 0.0;

      positions.add(Position(
        ticker: ticker,
        instrumento: map['instrumento'] as String?,
        volumenTotal: volumenTotal,
        precioMedio: precioMedio,
        invertidoTotal: invertidoTotal,
        numeroCompras: map['numero_compras'] as int,
        ultimaCompra: map['ultima_compra'] != null
            ? DateTime.parse(map['ultima_compra'] as String)
            : null,
      ));
    }
    return positions;
  }

  // ==================== PLAN DE INVERSIÓN ====================

  Future<int> insertOrUpdatePlan(InvestmentPlan plan) async {
    final db = await database;
    return await db.insert(
      'plan_inversion',
      plan.toMap()..remove('id'),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> batchSavePlans(List<InvestmentPlan> plans) async {
    final db = await database;
    await db.transaction((txn) async {
      for (final plan in plans) {
        await txn.insert(
          'plan_inversion',
          plan.toMap()..remove('id'),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<List<InvestmentPlan>> getInvestmentPlan() async {
    final db = await database;
    final maps = await db.query(
      'plan_inversion',
      where: 'activo = ?',
      whereArgs: [1],
      orderBy: 'ticker ASC',
    );
    return maps.map((map) => InvestmentPlan.fromMap(map)).toList();
  }

  Future<void> deleteAllPlans() async {
    final db = await database;
    await db.update('plan_inversion', {'activo': 0});
  }

  Future<int> deletePlan(int id) async {
    final db = await database;
    return await db.update(
      'plan_inversion',
      {'activo': 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ==================== ESTADÍSTICAS ====================

  Future<double> getTotalInvertido() async {
    final db = await database;
    final result = await db.rawQuery('''
      SELECT SUM(ABS(volumen * precio)) as total
      FROM transacciones
      WHERE (LOWER(tipo) LIKE '%stock%' OR LOWER(tipo) LIKE '%purchase%' OR LOWER(tipo) LIKE '%buy%' OR LOWER(tipo) = 'compra')
    ''');
    return (result.first['total'] as num?)?.toDouble() ?? 0;
  }

  Future<Map<String, double>> getInversionPorMes() async {
    final db = await database;
    final maps = await db.rawQuery('''
      SELECT
        strftime('%Y-%m', fecha) as mes,
        SUM(ABS(volumen * precio)) as total
      FROM transacciones
      WHERE (LOWER(tipo) LIKE '%stock%' OR LOWER(tipo) LIKE '%purchase%' OR LOWER(tipo) LIKE '%buy%' OR LOWER(tipo) = 'compra')
      GROUP BY strftime('%Y-%m', fecha)
      ORDER BY mes ASC
    ''');

    final result = <String, double>{};
    for (final map in maps) {
      result[map['mes'] as String] = (map['total'] as num).toDouble();
    }
    return result;
  }

  Future<Map<String, double>> getDistribucionPorTicker() async {
    final db = await database;
    final maps = await db.rawQuery('''
      SELECT
        ticker,
        SUM(ABS(volumen * precio)) as total
      FROM transacciones
      WHERE (LOWER(tipo) LIKE '%stock%' OR LOWER(tipo) LIKE '%purchase%' OR LOWER(tipo) LIKE '%buy%' OR LOWER(tipo) = 'compra')
        AND ticker IS NOT NULL AND ticker != ''
      GROUP BY ticker
      ORDER BY total DESC
    ''');

    final result = <String, double>{};
    for (final map in maps) {
      if (map['ticker'] != null && map['ticker'] != '') {
        result[map['ticker'] as String] = (map['total'] as num).toDouble();
      }
    }
    return result;
  }

  // ==================== IMPORTACIONES ====================

  Future<int> insertImportacion({
    required int entidadId,
    required String archivo,
    required int registros,
  }) async {
    final db = await database;
    return await db.insert('importaciones', {
      'entidad_id': entidadId,
      'archivo': archivo,
      'fecha_import': DateTime.now().toIso8601String(),
      'registros': registros,
    });
  }

  Future<List<Map<String, dynamic>>> getImportaciones() async {
    final db = await database;
    return await db.query('importaciones', orderBy: 'fecha_import DESC');
  }
}
