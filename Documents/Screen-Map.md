# Mapa de Pantallas: inversion_app

## Pantalla 1: `HomeScreen` (lib/screens/home_screen.dart)

**Ruta:** `/` (punto de entrada)
**Tipo:** `StatefulWidget`
**Nav:** `NavigationBar` con 5 destinos (Dashboard, Posiciones, Plan, Gráficos, Importar)

### Variables de Estado

| Variable | Ámbito | Tipo | Inicial | Leída por | Escrita por |
|----------|--------|------|---------|-----------|-------------|
| `_selectedIndex` | local (State) | `int` | `0` | `_buildBody()`, `NavigationBar` | `onDestinationSelected` |
| `appState.isLoading` | global (AppState) | `bool` | `false` | DashboardView | `loadData()` |
| `appState.transactions` | global | `List<Transaction>` | `[]` | DashboardView | `loadData()` |
| `appState.positions` | global | `List<Position>` | `[]` | DashboardView | `loadData()` |
| `appState.lastImport` | global | `DateTime?` | `null` | DashboardView | `loadData()` |
| `appState.statistics` | global | `StatisticsService` | — | DashboardView | constructor AppState |

### UI Elements y Acciones

#### NavigationBar
| Elemento | Tipo | Acción |
|----------|------|--------|
| Dashboard (tab 0) | `NavigationDestination` | `setState(() => _selectedIndex = 0)` → muestra `DashboardView` |
| Posiciones (tab 1) | `NavigationDestination` | `setState(() => _selectedIndex = 1)` → muestra `PositionsScreen` |
| Plan (tab 2) | `NavigationDestination` | `setState(() => _selectedIndex = 2)` → muestra `PlanScreen` |
| Gráficos (tab 3) | `NavigationDestination` | `setState(() => _selectedIndex = 3)` → muestra `ChartsScreen` |
| Importar (tab 4) | `NavigationDestination` | `setState(() => _selectedIndex = 4)` → muestra `ImportScreen` |

#### DashboardView (tab 0)
| Elemento | Tipo | Acción / Trigger |
|----------|------|------------------|
| AppBar "Dashboard" | `AppBar` | Solo título |
| Total Invertido | `Card` | Muestra `stats?.totalInvertido ?? 0` desde `getDashboardStats()` |
| Posiciones count | `_StatCard` | Muestra `stats?.numeroPosiciones ?? 0` |
| Transacciones count | `_StatCard` | Muestra `appState.transactions.length` |
| Última importación | `Card` | Muestra `appState.lastImport` si no es null |
| Top Posiciones | `ListTile` (x5) | Mapea `appState.positions.take(5)`, muestra ticker, instrumento, invertido, valor estimado |

**Side Effects:** `initState` → `addPostFrameCallback` → `appState.loadData()` (carga completa de DB)

---

## Pantalla 2: `PositionsScreen` (lib/screens/positions_screen.dart)

**Tipo:** `StatelessWidget`

### Variables Leídas

| Variable | Origen |
|----------|--------|
| `appState.isLoading` | AppState |
| `appState.positions` | AppState |
| `currencyFormat` | Local (`NumberFormat.currency(symbol: '€')`) |
| `numberFormat` | Local (`NumberFormat('#,##0.####')`) |

### UI Elements y Acciones

| Elemento | Tipo | Acción |
|----------|------|--------|
| AppBar "Posiciones" | `AppBar` | Solo título |
| EmptyState | Widget condicional | Si `positions.isEmpty` → icono + texto "Importa un Excel" |
| Lista de posiciones | `ListView.builder` | Itera `appState.positions` |
| Card → ExpansionTile | `ExpansionTile` | Tap → expande/contrae detalles |
| CircleAvatar (ticker) | `CircleAvatar` | Muestra iniciales del ticker |
| Botón de detalle (ticker) | `Text` en título | Muestra ticker |
| `_DetailRow` (x6) | Widget interno | Muestra: Volumen total, Precio medio, Invertido total, Valor estimado, Número de compras, Última compra |

**Side Effects:** Ninguno. Es puramente presentacional.

---

## Pantalla 3: `PlanScreen` (lib/screens/plan_screen.dart)

**Tipo:** `StatelessWidget`

### Variables Leídas

| Variable | Origen |
|----------|--------|
| `appState.isLoading` | AppState |
| `appState.investmentPlan` | AppState |
| `appState.statistics.getPlanVsReal()` | StatisticsService (vía AppState) |
| `currencyFormat` | Local |
| `snapshot.data` | FutureBuilder |

### Variables Escritas (a través de AppState)

| Variable | Método que la escribe |
|----------|----------------------|
| `investmentPlan` | `addOrUpdatePlan()`, `deletePlan()`, `loadData()` |
| `error` | `addOrUpdatePlan()`, `deletePlan()` |

### UI Elements y Acciones

#### AppBar
| Elemento | Acción |
|----------|--------|
| Botón "Eliminar todos" (`Icons.delete_sweep`) | `_deleteAllPlans(context)` → diálogo confirmación → `appState.deletePlan(id)` para cada plan |
| Botón "Importar clipboard" (`Icons.paste`) | `_showImportFromClipboardDialog(context)` → `_ImportPlanFromClipboardDialog` → `appState.addOrUpdatePlan(plan)` |
| Botón "Añadir" (`Icons.add`) | `_showAddPlanDialog(context)` |

#### Body
| Elemento | Acción |
|----------|--------|
| EmptyState (sin plan) | Muestra icono + botón "Crear plan" → `_showAddPlanDialog` |
| Card Resumen del Plan | Muestra Teórico, Real, Déficit (fold sobre `planData`) |
| Detalle por activo | Mapea `planData` → `_PlanCard` por cada activo |
| `_PlanCard` (por activo) | Muestra ticker, instrumento, inversión inicial, mensual, total invertido, teórico, real, déficit/exceso, % cumplimiento |
| Botón eliminar en `_PlanCard` | `onDelete` → `_deletePlan(context, p)` → diálogo confirmación → `appState.deletePlan(plan.id!)` |
| Tap en `_PlanCard` (editar) | `onEdit` → `_showEditPlanDialog(context, p)` |

#### Diálogos
| Diálogo | Controles | Acción |
|---------|-----------|--------|
| `_showPlanDialog` (Nuevo/Editar) | 3x TextField (ticker, objetivo, mensual) + Cancelar + Guardar | Guardar → `InvestmentPlan(...)` → `appState.addOrUpdatePlan(plan)` → `Navigator.pop` |
| `_ImportPlanFromClipboardDialog` | TextField para pegar datos + Guardar | Guardar → parsea líneas → `appState.addOrUpdatePlan(plan)` para cada uno |
| Confirmación eliminar plan | Cancelar + Eliminar | Eliminar → `appState.deletePlan(plan.id!)` |
| Confirmación eliminar todo | Cancelar + Eliminar todo | Eliminar todo → itera `investmentPlan` y llama `deletePlan` |

**Side Effects:** Cualquier acción CRUD → `appState.addOrUpdatePlan()` o `deletePlan()` → `loadData()` → `notifyListeners()` → reconstrucción del UI.

---

## Pantalla 4: `ChartsScreen` (lib/screens/charts_screen.dart)

**Tipo:** `StatefulWidget`

### Variables de Estado

| Variable | Ámbito | Tipo | Inicial |
|----------|--------|------|---------|
| `touchedPieIndex` | local (State) | `int?` | `null` |

### Variables Leídas

| Variable | Origen |
|----------|--------|
| `appState.isLoading` | AppState |
| `appState.positions` | AppState |
| `appState.statistics.getDistribucion()` | StatisticsService |
| `appState.statistics.getComparativoActivos()` | StatisticsService |
| `appState.statistics.getInversionMensual()` | StatisticsService |
| `currencyFormat` | Local |

### UI Elements y Acciones

#### Gráfico 1: Distribución por Activo (PieChart)
| Elemento | Acción |
|----------|--------|
| PieChart interactivo | Tap en sector → `setState(() => touchedPieIndex = index)` → sector se expande (radius 110 vs 100) |
| Badge en sectores grandes (>15% del mayor) | Muestra ticker sobre el sector |
| Leyenda de distribución | Tabla con hasta 8 tickers + valor + porcentaje |

#### Gráfico 2: Comparativo por Activo (GroupedBarChart)
| Elemento | Acción |
|----------|--------|
| Barras agrupadas (3 por activo) | Valor estimado (verde), Invertido (azul), Teórico (ámbar) |
| Tooltip en barra | Tap → muestra ticker + tipo + valor formateado |
| Leyenda | Wrap con 3 items: Valor estimado, Invertido, Teórico |
| Nota de corte | Si hay más activos de los que caben: "Mostrando N de M activos" |

#### Gráfico 3: Inversión Acumulada (LineChart)
| Elemento | Acción |
|----------|--------|
| Línea curva con dots | Puntos rojos en valores, el último más grande |
| Tooltip en punto | Tap → muestra mes + acumulado |
| Línea horizontal punteada | Valor actual al final |
| Área bajo la línea | Gradient semitransparente |
| Summary row | Total acumulado actual con color |

**Side Effects:** Tap en pie chart → `setState` → reconstrucción del pie con el sector tocado expandido.

---

## Pantalla 5: `ImportScreen` (lib/screens/import_screen.dart)

**Tipo:** `StatelessWidget`

### Variables Leídas

| Variable | Origen |
|----------|--------|
| `appState.isLoading` | AppState |
| `appState.error` | AppState |
| `appState.lastImport` | AppState |
| `appState.transactions` | AppState |
| `appState.positions` | AppState |

### UI Elements y Acciones

| Elemento | Tipo | Acción |
|----------|------|--------|
| AppBar "Importar Excel" | `AppBar` | Solo título |
| Card "Seleccionar archivo Excel" | `Card` | Descripción + botón |
| Botón "Seleccionar archivo" | `ElevatedButton.icon` | → `_selectAndImportFile(context)` |
| Error card | Widget condicional | Si `appState.error != null` → muestra error + botón copiar |
| Botón copiar error | `IconButton(Icons.copy)` | → `Clipboard.setData(...)` + SnackBar |
| Última importación | Widget condicional | Si `appState.lastImport != null` → `AnimatedCard` con fecha, transacciones, posiciones |
| Botón "Borrar todos los datos" | `OutlinedButton` | → `_showClearConfirmation(context)` → diálogo → `appState.clearAllData()` |

#### Flujo de `_selectAndImportFile`
```
1. FilePicker.platform.pickFiles(type: .custom, allowed: ['.xlsx'])
2. ¿Hay transacciones existentes (appState.transactions.isNotEmpty)?
   ├── Sí: _showConflictDialog()
   │     ├── "Cancelar" → return
   │     ├── "Omitir duplicados" → importExcel(filePath, replaceExisting: false)
   │     └── "Reemplazar todo" → importExcel(filePath, replaceExisting: true)
   └── No: importExcel(filePath)
3. SnackBar: "Se importaron N registros"
4. En caso de error: SnackBar: "Error al importar: ..."
```

#### Diálogo de conflicto
| Botón | Valor retorno | Efecto |
|-------|--------------|--------|
| Cancelar | `null` | Aborta |
| Omitir duplicados | `'omitir'` | `importExcel(filePath, replaceExisting: false)` |
| Reemplazar todo | `'replace'` | `importExcel(filePath, replaceExisting: true)` |

#### Confirmación de borrado
| Botón | Acción |
|-------|--------|
| Cancelar | `Navigator.pop` |
| Borrar | `appState.clearAllData()` + `Navigator.pop` |

**Side Effects:**
- Importar → `appState.importExcel()` → DB insert → `loadData()` → `notifyListeners()` → todos los screens se actualizan
- Borrar → `appState.clearAllData()` → `deleteAllTransactions()` → `loadData()` → mismo efecto cascada
