import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class PositionsScreen extends StatelessWidget {
  const PositionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(symbol: '€');
    final numberFormat = NumberFormat('#,##0.####');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Posiciones'),
      ),
      body: Consumer<AppState>(
        builder: (context, appState, child) {
          if (appState.isLoading) {
            return const LoadingWidget(message: 'Cargando posiciones...');
          }

          if (appState.positions.isEmpty) {
            return const EmptyStateWidget(
              icon: Icons.account_balance_wallet_outlined,
              title: 'No hay posiciones',
              subtitle: 'Importa un Excel para ver tus posiciones',
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: appState.positions.length,
            itemBuilder: (context, index) {
              final position = appState.positions[index];
              return AnimatedCard(
                index: index,
                child: Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ExpansionTile(
                    leading: CircleAvatar(
                      backgroundColor: AppColors.primaryLight.withValues(alpha: 0.15),
                      child: Text(
                        position.ticker.contains('.')
                            ? position.ticker.substring(0, position.ticker.indexOf('.')).toUpperCase()
                            : position.ticker.substring(0, position.ticker.length.clamp(0, 3)).toUpperCase(),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ),
                    title: Text(
                      position.ticker,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    subtitle: Text(
                      position.instrumento ?? '',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    trailing: Text(
                      currencyFormat.format(position.invertidoTotal),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: AppColors.primaryDark,
                      ),
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            _DetailRow(
                              label: 'Volumen total',
                              value: numberFormat.format(position.volumenTotal),
                            ),
                            _DetailRow(
                              label: 'Precio medio',
                              value: currencyFormat.format(position.precioMedio),
                            ),
                            _DetailRow(
                              label: 'Invertido total',
                              value: currencyFormat.format(position.invertidoTotal),
                            ),
                            _DetailRow(
                              label: 'Valor estimado',
                              value: currencyFormat.format(position.valorActual),
                              valueColor: AppColors.success,
                            ),
                            _DetailRow(
                              label: 'Número de compras',
                              value: '${position.numeroCompras}',
                            ),
                            if (position.ultimaCompra != null)
                              _DetailRow(
                                label: 'Última compra',
                                value: DateFormat('dd/MM/yyyy')
                                    .format(position.ultimaCompra!),
                              ),
                          ],
                        ),
                      ),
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

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _DetailRow({required this.label, required this.value, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: valueColor ?? AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}