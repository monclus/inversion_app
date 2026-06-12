# Documento de Referencia del Proyecto: inversion_app

## 1. Estructura del Proyecto

```
lib/
├── main.dart                          # Punto de entrada
├── models/
│   ├── transaction.dart               # Modelo Transaction
│   ├── position.dart                  # Modelo Position
│   └── investment_plan.dart           # Modelo InvestmentPlan
├── screens/
│   ├── home_screen.dart               # Navegación principal + Dashboard
│   ├── positions_screen.dart          # Lista de posiciones
│   ├── plan_screen.dart               # Plan de inversión
│   ├── charts_screen.dart             # Gráficos y estadísticas
│   └── import_screen.dart             # Importación Excel
├── services/
│   ├── app_state.dart                 # Estado global (ChangeNotifier)
│   ├── database_service.dart          # SQLite (singleton)
│   ├── excel_parser_service.dart      # Parseo de Excel (singleton)
│   └── statistics_service.dart        # Cálculos estadísticos
├── theme/
│   └── app_theme.dart                 # Constantes de color + ThemeData
└── widgets/
    └── common_widgets.dart            # Widgets reutilizables
```

No hay router. La navegación se maneja con un `NavigationBar` + `_selectedIndex` + `switch` en `HomeScreen`.

---

## 2. Modelos

### `lib/models/transaction.dart`

| Símbolo | Tipo | Descripción |
|---------|------|-------------|
| `Transaction` | `class` | Transacción financiera individual |
| `Transaction.id` | `int?` | PK autoincremental |
| `Transaction.entidadId` | `int?` | FK a entidad |
| `Transaction.fecha` | `DateTime` | Fecha de la transacción |
| `Transaction.tipo` | `String` | Tipo (ej. "Stock Purchase") |
| `Transaction.ticker` | `String?` | Símbolo del activo |
| `Transaction.instrumento` | `String?` | Nombre del instrumento |
| `Transaction.volumen` | `double?` | Volumen de la operación |
| `Transaction.precio` | `double?` | Precio unitario |
| `Transaction.cantidad` | `double` | Cantidad (amount) |
| `Transaction.comentario` | `String?` | Comentario adicional |

**Métodos:**
- `toMap()` → `Map<String, dynamic>` — Serializa a mapa para SQLite
- `Transaction.fromMap(Map)` — Constructor factory desde mapa
- `copyWith(...)` → `Transaction` — Copia con campos opcionales

### `lib/models/position.dart`

| Símbolo | Tipo | Descripción |
|---------|------|-------------|
| `Position` | `class` | Posición agregada por ticker |
| `Position.ticker` | `String` | Símbolo del activo |
| `Position.instrumento` | `String?` | Nombre del instrumento |
| `Position.volumenTotal` | `double` | Suma de volumen |
| `Position.precioMedio` | `double` | Precio medio ponderado |
| `Position.invertidoTotal` | `double` | Total invertido |
| `Position.numeroCompras` | `int` | Conteo de compras |
| `Position.ultimaCompra` | `DateTime?` | Fecha de última compra |

**Propiedades computadas:**
- `valorActual` → `double` — `volumenTotal * precioMedio`

**Métodos:**
- `toMap()` → `Map<String, dynamic>`
- `Position.fromMap(Map)` → `Position`

### `lib/models/investment_plan.dart`

| Símbolo | Tipo | Descripción |
|---------|------|-------------|
| `InvestmentPlan` | `class` | Plan de inversión por activo |
| `InvestmentPlan.id` | `int?` | PK |
| `InvestmentPlan.ticker` | `String` | Símbolo del activo |
| `InvestmentPlan.aportacionesMensual` | `double` | Aportación mensual planificada |
| `InvestmentPlan.objetivoInicial` | `double` | Inversión inicial objetivo |
| `InvestmentPlan.activo` | `bool` | Si el plan está activo |

**Métodos:**
- `toMap()` → `Map<String, dynamic>`
- `InvestmentPlan.fromMap(Map)` → `InvestmentPlan`
- `copyWith(...)` → `InvestmentPlan`

---

## 3. Servicios

### `lib/services/database_service.dart` — Singleton

**Rol:** Capa de persistencia SQLite. Crea y administra 4 tablas: `entidades`, `transacciones`, `plan_inversion`, `importaciones`.

| Método | Parámetros | Retorno | Propósito |
|--------|-----------|---------|-----------|
| `database` (getter) | — | `Future<Database>` | Obtiene/inicializa la DB |
| `insertTransaction` | `Transaction t` | `Future<int>` | Inserta 1 transacción |
| `insertTransactions` | `List<Transaction>` | `Future<int>` | Inserta lote, retorna insertados |
| `getAllTransactions` | — | `Future<List<Transaction>>` | Todas las transacciones ordenadas por fecha DESC |
| `getTransactionsByTicker` | `String ticker` | `Future<List<Transaction>>` | Transacciones por ticker |
| `getTransactionsByDateRange` | `DateTime start, end` | `Future<List<Transaction>>` | Transacciones en rango de fechas |
| `deleteAllTransactions` | — | `Future<int>` | Elimina todas las transacciones |
| `getPositions` | — | `Future<List<Position>>` | Agrega posiciones por ticker (SQL raw) |
| `getTotalInvertido` | — | `Future<double>` | Suma total invertido (SQL raw) |
| `insertOrUpdatePlan` | `InvestmentPlan` | `Future<int>` | Upsert en plan_inversion |
| `getInvestmentPlan` | — | `Future<List<InvestmentPlan>>` | Planes activos ordenados por ticker |
| `updatePlan` | `InvestmentPlan` | `Future<int>` | Update por id |
| `deletePlan` | `int id` | `Future<int>` | Soft-delete (activo=0) |
| `insertImportacion` | `entidadId, archivo, registros` | `Future<int>` | Registra importación |
| `getImportaciones` | — | `Future<List<Map>>` | Historial de importaciones |
| `getInversionPorMes` | — | `Future<Map<String, double>>` | Suma invertida agrupada por mes (SQL raw) |
| `getDistribucionPorTicker` | — | `Future<Map<String, double>>` | Suma invertida agrupada por ticker (SQL raw) |

**Dependencias:** `sqflite`, `path`, modelos `Transaction`, `Position`, `InvestmentPlan`

### `lib/services/excel_parser_service.dart` — Singleton

**Rol:** Parsea archivos Excel (.xlsx) con la hoja "Cash Operations" y extrae transacciones.

| Método | Parámetros | Retorno | Propósito |
|--------|-----------|---------|-----------|
| `parseExcelFile` | `String filePath` | `Future<List<Transaction>>` | Lee Excel, busca hoja "Cash Operations", parsea filas hasta fila "Total" |

**Métodos auxiliares privados:**
- `_getCellValue(row, index)` → `dynamic` — Extrae valor de celda
- `_parseDate(value)` → `DateTime?` — Parsea fecha multi-formato
- `_parseTimeCell(value)` → `DateTime?` — Parsea celda de tiempo
- `_parseNumber(value)` → `double` — Parsea número (maneja coma decimal)

**Regex:** `_openBuyRegex` = `OPEN BUY (\d+[.,]?\d*)(?:/[\d.,]+)? @ (\d+[.,]?\d*)`

### `lib/services/statistics_service.dart`

**Rol:** Computa estadísticas a partir de datos de posiciones y planes. No es singleton; se instancia en `AppState` con callbacks.

**Dependencias inyectadas (callbacks):**
- `getPositions` → `Future<List<Position>>`
- `getTotalInvertido` → `Future<double>`
- `getInvestmentPlan` → `Future<List<InvestmentPlan>>`
- `getInversionPorMes` → `Future<Map<String, double>>`
- `getDistribucionPorTicker` → `Future<Map<String, double>>`

| Método | Retorno | Propósito |
|--------|---------|-----------|
| `getDashboardStats()` | `Future<DashboardStats>` | Total invertido + número posiciones + distribución |
| `getPlanVsReal()` | `Future<List<PlanVsReal>>` | Compara plan teórico vs real por ticker |
| `getInversionMensual()` | `Future<List<InversionMensual>>` | Serie mensual con acumulado |
| `getDistribucion()` | `Future<List<DistribucionActivo>>` | Distribución porcentual por activo |
| `getComparativoActivos()` | `Future<List<ActivoComparativo>>` | Valor estimado vs invertido vs teórico por activo |

**Modelos internos:** `DashboardStats`, `PlanVsReal`, `InversionMensual`, `DistribucionActivo`, `ActivoComparativo`

### `lib/services/app_state.dart` — ChangeNotifier (Provider)

**Rol:** Estado global de la aplicación. Expone datos y opera como fachada sobre DatabaseService y ExcelParserService.

| Propiedad | Tipo | Inicial | Lectura/Escritura |
|-----------|------|---------|-------------------|
| `transactions` | `List<Transaction>` | `[]` | Se lee en HomeScreen, se escribe en `loadData()` |
| `positions` | `List<Position>` | `[]` | Se lee en HomeScreen, PositionsScreen, ChartsScreen; se escribe en `loadData()` |
| `investmentPlan` | `List<InvestmentPlan>` | `[]` | Se lee en PlanScreen; se escribe en `loadData()` |
| `isLoading` | `bool` | `false` | Se lee en todos los screens; se escribe en `loadData()`, `importExcel()`, `clearAllData()` |
| `error` | `String?` | `null` | Se lee en ImportScreen; se escribe en `loadData()`, `importExcel()`, etc. |
| `lastImport` | `DateTime?` | `null` | Se lee en HomeScreen e ImportScreen; se escribe en `loadData()` |
| `statistics` | `StatisticsService` | `late final` | Inicializado en constructor |

| Método | Parámetros | Retorno | Propósito |
|--------|-----------|---------|-----------|
| `loadData()` | — | `Future<void>` | Carga transacciones, posiciones, plan e importaciones desde DB |
| `importExcel(filePath, {replaceExisting})` | `String, bool` | `Future<int>` | Parsea Excel, inserta en DB, recarga datos |
| `addOrUpdatePlan(plan)` | `InvestmentPlan` | `Future<void>` | Upsert plan + recarga datos |
| `deletePlan(id)` | `int` | `Future<void>` | Soft-delete plan + recarga datos |
| `clearAllData()` | — | `Future<void>` | Elimina todas las transacciones + recarga |

**Constantes:** `maxFileSizeBytes = 50 * 1024 * 1024` (declarada pero no utilizada)

---

## 4. Interacciones y Flujo de Datos

### Diagrama de Flujo: Importación de Excel

```
Usuario → ImportScreen
  → _selectAndImportFile()
    → FilePicker.platform.pickFiles()  [selector SO]
    → ¿Hay transacciones existentes?
      → Sí: _showConflictDialog() → "reemplazar" | "omitir duplicados" | "cancelar"
      → No: continúa
    → appState.importExcel(filePath, replaceExisting)
      → _excelParser.parseExcelFile(filePath)  [lectura Excel]
      → _database.insertTransactions(transactions)  [SQLite]
      → _database.insertImportacion(...)  [registro histórico]
      → loadData()  [recarga completa]
        → _database.getAllTransactions()
        → _database.getPositions()
        → _database.getInvestmentPlan()
        → _database.getImportaciones()
      → notifyListeners()
    → SnackBar: "Se importaron N registros"
```

### Diagrama de Flujo: Carga inicial

```
main.dart → runApp → MyApp → HomeScreen
  → initState:
    → context.read<AppState>().loadData()
      → _database.getAllTransactions()
      → _database.getPositions()
      → _database.getInvestmentPlan()
      → _database.getImportaciones()
      → notifyListeners()
    → Consumer<AppState> en cada screen se actualiza
```

### Diagrama de Flujo: Plan vs Real

```
PlanScreen → Consumer<AppState>
  → appState.statistics.getPlanVsReal()
    → getPositions() (callback a _database.getPositions)
    → getInvestmentPlan() (callback a _database.getInvestmentPlan)
    → Para cada plan con aportaciones > 0:
      → calcular teórico = objetivoInicial + (aportacionMensual * meses)
      → buscar real en posicionData[pos.ticker]
      → calcular déficit y porcentaje
    → ordenar por invertidoReal DESC
```

### Flujo de Estado: Provider → Widgets

```
AppState (ChangeNotifier)
  ├── Consumer<AppState> en HomeScreen → DashboardView
  │     ├── appState.isLoading → CircularProgressIndicator
  │     ├── appState.transactions.isEmpty → EmptyStateWidget
  │     ├── appState.statistics.getDashboardStats() → FutureBuilder
  │     ├── appState.lastImport → última importación
  │     └── appState.positions → Top 5 posiciones
  │
  ├── Consumer<AppState> en PositionsScreen → ListView
  │     ├── appState.isLoading
  │     ├── appState.positions.isEmpty → EmptyState
  │     └── appState.positions → ExpansionTile cards
  │
  ├── Consumer<AppState> en PlanScreen
  │     ├── appState.isLoading
  │     ├── appState.statistics.getPlanVsReal() → FutureBuilder
  │     └── appState.investmentPlan → usado en CRUD
  │
  ├── Consumer<AppState> en ChartsScreen
  │     ├── appState.isLoading
  │     ├── appState.positions.isEmpty → EmptyStateWidget
  │     ├── appState.statistics.getDistribucion() → PieChart
  │     ├── appState.statistics.getComparativoActivos() → BarChart
  │     └── appState.statistics.getInversionMensual() → LineChart
  │
  └── Consumer<AppState> en ImportScreen
        ├── appState.isLoading → LoadingWidget
        ├── appState.error → Card de error
        ├── appState.lastImport → Card de última importación
        └── appState.transactions → botón "Borrar todos los datos"
```

---

## 5. Tema y Estilo

### `lib/theme/app_theme.dart`

**`AppColors`** — Paleta de colores estática:
- `primaryDark: #1E3A5F`, `primary: #2E5A8F`, `primaryLight: #4A7AAB`
- `accent: #FFB300`, `accentLight: #FFD54F`
- `success: #2E7D32`, `warning: #F57C00`, `error: #C62828`
- `background: #F5F7FA`, `surface: #FFFFFF`
- `textPrimary: #1A1A2E`, `textSecondary: #5A6178`, `textTertiary: #8E95A3`
- `divider: #E0E4E8`, `border: #CBD0D8`

**`AppTheme`** — Temas Material 3:
- `lightTheme` → `ThemeData` completo con AppBar, Card, NavigationBar, Button, InputDecoration, Dialog, TextTheme, etc.
- `darkTheme` → `ThemeData` parcial (AppBar, Card, colores básicos)

**Nota:** `AppTheme` está definido pero **no se aplica** en `main.dart`. En su lugar se usan temas genéricos con `ColorScheme.fromSeed`.

### `lib/widgets/common_widgets.dart`

| Widget | Props | Propósito |
|--------|-------|-----------|
| `EmptyStateWidget` | `icon, title, subtitle?, action?` | Estado vacío con icono circular |
| `StatCard` | `title, value, icon, iconColor?, valueColor?` | Tarjeta de estadística con icono |
| `AnimatedCard` | `child, index, delay` | Tarjeta con animación fade+slide al aparecer |
| `LoadingWidget` | `message?` | Indicador de carga centrado |
| `InfoCard` | `title, value, icon?, valueColor?, backgroundColor?` | Tarjeta informativa con icono y sombra |

---

## 6. Notas Arquitectónicas

- **Patrón de estado:** Provider + ChangeNotifier (`AppState`)
- **Singleton:** `DatabaseService` y `ExcelParserService` (factory constructor)
- **Lazy initialization:** `AppState.statistics` se inicializa en constructor con callbacks a `_database`
- **Sin router:** Navegación por índice en `HomeScreen`
- **Soft-delete:** Planes se marcan `activo = 0` en lugar de borrarse
- **DB version:** v1, creada en `_onCreate`
- **Web guard:** AppState verifica `_isWeb` y bloquea operaciones de DB en web
- **Los screens HomeScreen y PositionsScreen no usan el theme personalizado** (usan estilos inline)
