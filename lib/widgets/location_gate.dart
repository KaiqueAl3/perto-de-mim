import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import '../providers/location_provider.dart';
import '../theme/app_theme.dart';
import 'states.dart';

/// Garante que há localização antes de renderizar o conteúdo da aba.
/// Mostra loading, ou um card explicando por que a localização é necessária.
class LocationGate extends StatelessWidget {
  final Widget Function(BuildContext context, Position position) builder;
  const LocationGate({super.key, required this.builder});

  @override
  Widget build(BuildContext context) {
    return Consumer<LocationProvider>(
      builder: (context, loc, _) {
        switch (loc.status) {
          case LocationStatus.ready:
            return builder(context, loc.position!);
          case LocationStatus.loading:
          case LocationStatus.idle:
            return const LoadingState(message: 'Obtendo sua localização...');
          case LocationStatus.error:
            return _PermissionView(loc: loc);
        }
      },
    );
  }
}

class _PermissionView extends StatelessWidget {
  final LocationProvider loc;
  const _PermissionView({required this.loc});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spaceXl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.location_off, size: 60, color: theme.colorScheme.error),
            const SizedBox(height: AppTheme.spaceMd),
            Text('Precisamos da sua localização',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: AppTheme.spaceSm),
            Text(
              '${loc.error}\n\nO app usa sua localização para mostrar lugares próximos, '
              'calcular rotas e personalizar recomendações.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: AppTheme.spaceLg),
            Wrap(
              spacing: AppTheme.spaceSm,
              runSpacing: AppTheme.spaceSm,
              alignment: WrapAlignment.center,
              children: [
                if (!loc.permanentlyDenied)
                  FilledButton.icon(
                    onPressed: () => loc.init(),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Permitir e tentar'),
                  ),
                OutlinedButton(
                  onPressed: () => loc.openAppSettings(),
                  child: const Text('Configurações do app'),
                ),
                OutlinedButton(
                  onPressed: () => loc.openLocationSettings(),
                  child: const Text('Ativar GPS'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
