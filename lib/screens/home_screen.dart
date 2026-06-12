import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/app_state.dart';
import '../models/statistics_models.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'positions_screen.dart';
import 'plan_screen.dart';
import 'charts_screen.dart';
import 'import_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppState>().loadData();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        transitionBuilder: (child, animation) {
          return FadeTransition(
            opacity: animation,
            child: child,
          );
        },
        child: _buildBody(),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet),
            label: 'Posiciones',
          ),
          NavigationDestination(
            icon: Icon(Icons.trending_up_outlined),
            selectedIcon: Icon(Icons.trending_up),
            label: 'Plan',
          ),
          NavigationDestination(
            icon: Icon(Icons.pie_chart_outline),
            selectedIcon: Icon(Icons.pie_chart),
            label: 'Gráficos',
          ),
          NavigationDestination(
            icon: Icon(Icons.upload_file_outlined),
            selectedIcon: Icon(Icons.upload_file),
            label: 'Importar',
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    switch (_selectedIndex) {
      case 0:
        return const DashboardView(key: ValueKey('dashboard'));
      case 1:
        return const PositionsScreen(key: ValueKey('positions'));
      case 2:
        return const PlanScreen(key: ValueKey('plan'));
      case 3:
        return const ChartsScreen(key: ValueKey('charts'));
      case 4:
        return const ImportScreen(key: ValueKey('import'));
      default:
        return const DashboardView(key: ValueKey('dashboard'));
    }
  }
}

class DashboardView extends StatelessWidget {
  const DashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(symbol: '€');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
      ),
      body: Consumer<AppState>(
        builder: (context, appState, child) {
          if (appState.isLoading) {
            return const LoadingWidget(message: 'Cargando datos...');
          }

          if (appState.transactions.isEmpty) {
            return EmptyStateWidget(
              icon: Icons.account_balance_wallet_outlined,
              title: 'No hay datos importados',
              subtitle: 'Ve a "Importar" para añadir tu Excel',
              action: ElevatedButton.icon(
                onPressed: () {
                  context.read<AppState>().loadData();
                },
                icon: const Icon(Icons.refresh),
                label: const Text('Actualizar'),
              ),
            );
          }

          return FutureBuilder<DashboardData>(
            future: appState.statistics.getDashboardData(
              transactions: appState.transactions,
              priceService: appState.priceService,
            ),
            builder: (context, snapshot) {
              final data = snapshot.data;

              return RefreshIndicator(
                onRefresh: () => appState.loadData(),
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AnimatedCard(
                        index: 0,
                        child: Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                AppColors.primaryDark,
                                AppColors.primary,
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primaryDark.withAlpha(76),
                                blurRadius: 12,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.monetization_on,
                                      color: Colors.white70, size: 20),
                                  const SizedBox(width: 8),
                                  const Text(
                                    'Valor Total Estimado',
                                    style: TextStyle(
                                      fontSize: 16,
                                      color: Colors.white70,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                currencyFormat.format(data?.valorTotalEstimado ?? 0),
                                style: const TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: AnimatedCard(
                              index: 1,
                              child: StatCard(
                                title: 'Coste Total',
                                value: currencyFormat.format(
                                    data?.costeTotalInvertido ?? 0),
                                icon: Icons.account_balance_wallet,
                                iconColor: AppColors.primary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: AnimatedCard(
                              index: 2,
                              child: Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Column(
                                  children: [
                                    const Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.trending_up,
                                            color: AppColors.textSecondary,
                                            size: 16),
                                        SizedBox(width: 4),
                                        Text(
                                          'Plusvalía',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      currencyFormat
                                          .format(data?.plusvalia ?? 0),
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: (data?.plusvalia ?? 0) >= 0
                                            ? AppColors.success
                                            : AppColors.error,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${(data?.plusvaliaPercent ?? 0) >= 0 ? '+' : ''}${(data?.plusvaliaPercent ?? 0).toStringAsFixed(2)}%',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: (data?.plusvaliaPercent ?? 0) >= 0
                                            ? AppColors.success
                                            : AppColors.error,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (appState.lastImport != null) ...[
                        const SizedBox(height: 12),
                        AnimatedCard(
                          index: 3,
                          child: InfoCard(
                            title: 'Última importación',
                            value: DateFormat('dd/MM/yyyy HH:mm')
                                .format(appState.lastImport!),
                            icon: Icons.access_time,
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      AnimatedCard(
                        index: 4,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Top Posiciones',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (data == null || data.topPosiciones.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(16),
                          child: Text(
                            'Sin datos de posiciones',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        )
                      else
                        ...data.topPosiciones
                            .take(5)
                            .toList()
                            .asMap()
                            .entries
                            .map((entry) {
                          final pos = entry.value;
                          final isPositive = pos.plusvaliaPercent >= 0;
                          return AnimatedCard(
                            index: 5 + entry.key,
                            child: Card(
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 8,
                                ),
                                leading: CircleAvatar(
                                  backgroundColor: AppColors.primaryLight
                                      .withAlpha(38),
                                  child: Text(
                                    pos.ticker.length > 3
                                        ? pos.ticker.substring(0, 3)
                                        : pos.ticker,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primaryDark,
                                    ),
                                  ),
                                ),
                                title: Text(
                                  pos.ticker,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                subtitle: Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Text('Invertido',
                                                style: TextStyle(
                                                    fontSize: 10,
                                                    color:
                                                        AppColors.textTertiary)),
                                            Text(
                                              currencyFormat.format(pos.invertido),
                                              style: const TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w500),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.end,
                                          children: [
                                            const Text('Rendimiento',
                                                style: TextStyle(
                                                    fontSize: 10,
                                                    color:
                                                        AppColors.textTertiary)),
                                            Text(
                                              '${isPositive ? '+' : ''}${pos.plusvaliaPercent.toStringAsFixed(2)}%',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.bold,
                                                color: isPositive
                                                    ? AppColors.success
                                                    : AppColors.error,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}