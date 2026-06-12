import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/app_state.dart';
import '../models/investment_plan.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class PlanScreen extends StatelessWidget {
  const PlanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(symbol: '€');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Plan de Inversión'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep),
            tooltip: 'Eliminar todos los planes',
            onPressed: () => _deleteAllPlans(context),
          ),
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _showAddPlanDialog(context),
          ),
        ],
      ),
      body: Consumer<AppState>(
        builder: (context, appState, child) {
          if (appState.isLoading) {
            return const LoadingWidget(message: 'Cargando plan...');
          }

          return FutureBuilder(
            future: appState.statistics.getPlanVsReal().timeout(
              const Duration(seconds: 10),
              onTimeout: () => [],
            ),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const LoadingWidget(message: 'Cargando plan...');
              }

              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error, color: AppColors.error, size: 48),
                        const SizedBox(height: 16),
                        Text(
                          'Error: ${snapshot.error}',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                );
              }

              final planData = snapshot.data ?? [];

              if (planData.isEmpty) {
                return EmptyStateWidget(
                  icon: Icons.trending_up,
                  title: 'Sin plan configurado',
                  subtitle: 'Añade objetivos de inversión para cada activo',
                  action: ElevatedButton.icon(
                    onPressed: () => _showAddPlanDialog(context),
                    icon: const Icon(Icons.add),
                    label: const Text('Añadir objetivo'),
                  ),
                );
              }

              final totalTarget = planData.fold<double>(
                0, (sum, p) => sum + p.cantidadObjetivo);
              final totalInvested = planData.fold<double>(
                0, (sum, p) => sum + p.invertidoReal);
              final totalProgress = totalTarget > 0
                  ? (totalInvested / totalTarget * 100).clamp(0, 100)
                  : 0.0;

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  AnimatedCard(
                    index: 0,
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [AppColors.primaryDark, AppColors.primary],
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
                          const Text(
                            'Resumen del Plan',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: Colors.white70,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _SummaryItem(
                                label: 'Objetivo',
                                value: currencyFormat.format(totalTarget),
                              ),
                              _SummaryItem(
                                label: 'Invertido',
                                value: currencyFormat.format(totalInvested),
                              ),
                              _SummaryItem(
                                label: 'Progreso',
                                value: '${totalProgress.toStringAsFixed(1)}%',
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: totalProgress / 100,
                              backgroundColor: Colors.white24,
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                              minHeight: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Objetivos por activo',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  ...planData.asMap().entries.map((entry) => AnimatedCard(
                    index: 1 + entry.key,
                    child: _PlanRowCard(
                      plan: entry.value,
                      currencyFormat: currencyFormat,
                      onEdit: () => _showEditPlanDialog(context, entry.value),
                      onRemove: entry.value.tienePlan
                          ? () => _deletePlan(context, entry.value)
                          : null,
                    ),
                  )),
                  const SizedBox(height: 24),
                  Center(
                    child: TextButton.icon(
                      onPressed: () => _showAddPlanDialog(context),
                      icon: const Icon(Icons.add),
                      label: const Text('Añadir objetivo'),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  void _showAddPlanDialog(BuildContext context) {
    _showPlanDialog(context, null);
  }

  void _showEditPlanDialog(BuildContext context, dynamic planData) {
    _showPlanDialog(context, planData);
  }

  void _showPlanDialog(BuildContext context, dynamic existingPlan) {
    final appState = context.read<AppState>();
    final tickerController = TextEditingController(
      text: existingPlan?.ticker ?? '',
    );
    final objetivoController = TextEditingController(
      text: existingPlan?.cantidadObjetivo.toString() ?? '',
    );
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existingPlan == null ? 'Nuevo objetivo' : 'Editar objetivo'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: tickerController,
                decoration: const InputDecoration(
                  labelText: 'Ticker',
                  hintText: 'Ej: AAPL, MSFT',
                ),
                enabled: existingPlan == null,
                textCapitalization: TextCapitalization.characters,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'El ticker es obligatorio';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: objetivoController,
                decoration: const InputDecoration(
                  labelText: 'Cantidad objetivo (€)',
                  prefixText: '€ ',
                ),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'La cantidad objetivo es obligatoria';
                  }
                  final number = double.tryParse(value.replaceAll(',', '.'));
                  if (number == null || number < 0) {
                    return 'Introduce un número válido';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                final plan = InvestmentPlan(
                  id: existingPlan?.id,
                  ticker: tickerController.text.trim().toUpperCase(),
                  cantidadObjetivo: double.tryParse(
                    objetivoController.text.replaceAll(',', '.'),
                  ) ?? 0,
                );
                appState.addOrUpdatePlan(plan);
                Navigator.pop(ctx);
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  void _deletePlan(BuildContext context, dynamic planData) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar objetivo'),
        content: Text('¿Eliminar ${planData.ticker} del plan de inversión?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () {
              final appState = context.read<AppState>();
              final plan = appState.investmentPlan.where(
                (p) => p.ticker == planData.ticker,
              ).firstOrNull;
              if (plan?.id != null) {
                appState.deletePlan(plan!.id!);
              }
              Navigator.pop(ctx);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
  }

  void _deleteAllPlans(BuildContext context) {
    final appState = context.read<AppState>();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar plan completo'),
        content: const Text('¿Eliminar todos los objetivos? Esta acción no se puede deshacer.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () async {
              for (final plan in appState.investmentPlan) {
                if (plan.id != null) {
                  await appState.deletePlan(plan.id!);
                }
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Eliminar todo'),
          ),
        ],
      ),
    );
  }
}

class _SummaryItem extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white60,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

class _PlanRowCard extends StatelessWidget {
  final dynamic plan;
  final NumberFormat currencyFormat;
  final VoidCallback onEdit;
  final VoidCallback? onRemove;

  const _PlanRowCard({
    required this.plan,
    required this.currencyFormat,
    required this.onEdit,
    this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final isComplete = plan.progreso >= 100;
    final hasTarget = plan.cantidadObjetivo > 0;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        plan.ticker,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (plan.instrumento != null && plan.instrumento!.isNotEmpty)
                        Text(
                          plan.instrumento!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
                if (onRemove != null)
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: AppColors.error),
                    onPressed: onRemove,
                    tooltip: 'Eliminar objetivo',
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _PlanField(
                    label: 'Invertido',
                    value: currencyFormat.format(plan.invertidoReal),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: onEdit,
                    child: _PlanField(
                      label: 'Objetivo',
                      value: hasTarget
                          ? currencyFormat.format(plan.cantidadObjetivo)
                          : '—',
                      isHighlighted: true,
                      valueColor: AppColors.primary,
                    ),
                  ),
                ),
                Expanded(
                  child: _PlanField(
                    label: plan.deficit > 0 ? 'Déficit' : 'Completado',
                    value: plan.deficit > 0
                        ? currencyFormat.format(plan.deficit)
                        : '✓',
                    valueColor: plan.deficit > 0
                        ? AppColors.warning
                        : AppColors.success,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  flex: 4,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: plan.progreso / 100,
                      backgroundColor: AppColors.surface,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        isComplete ? AppColors.success : AppColors.primary,
                      ),
                      minHeight: 8,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${plan.progreso.toStringAsFixed(1)}%',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: isComplete ? AppColors.success : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PlanField extends StatelessWidget {
  final String label;
  final String value;
  final bool isHighlighted;
  final Color? valueColor;

  const _PlanField({
    required this.label,
    required this.value,
    this.isHighlighted = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: isHighlighted ? 14 : 12,
            fontWeight: isHighlighted ? FontWeight.bold : FontWeight.normal,
            color: valueColor ?? AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
