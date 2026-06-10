import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import '../../models/weather_info.dart';
import '../../providers/alerts_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/location_gate.dart';
import '../../widgets/states.dart';

class AlertsTab extends StatefulWidget {
  const AlertsTab({super.key});

  @override
  State<AlertsTab> createState() => _AlertsTabState();
}

class _AlertsTabState extends State<AlertsTab> {
  bool _loaded = false;

  void _ensureLoad(Position pos) {
    if (_loaded) return;
    _loaded = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context
          .read<AlertsProvider>()
          .load(lat: pos.latitude, lon: pos.longitude);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Alertas'),
        centerTitle: true,
      ),
      body: LocationGate(
        builder: (context, pos) {
          _ensureLoad(pos);
          return Consumer<AlertsProvider>(
            builder: (context, alerts, _) {
              if (alerts.status == AlertsStatus.loading ||
                  alerts.status == AlertsStatus.idle) {
                return const LoadingState(
                    message: 'Carregando clima e alertas...');
              }
              return RefreshIndicator(
                onRefresh: () =>
                    alerts.load(lat: pos.latitude, lon: pos.longitude),
                child: ListView(
                  padding: const EdgeInsets.all(AppTheme.spaceMd),
                  children: [
                    _WeatherCard(
                        weather: alerts.weather, error: alerts.weatherError),
                    const SizedBox(height: AppTheme.spaceMd),
                    Row(
                      children: [
                        Text('Alertas contextuais',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold)),
                        const SizedBox(width: 6),
                        const _AiTag(),
                      ],
                    ),
                    const SizedBox(height: AppTheme.spaceSm),
                    for (final a in alerts.alerts) _AlertCard(alert: a),
                    const SizedBox(height: AppTheme.spaceMd),
                    Text(
                      'Alertas de segurança e promoções são sugestões geradas por IA com base '
                      'no horário e na região — não são dados oficiais ao vivo.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color:
                              Theme.of(context).colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _WeatherCard extends StatelessWidget {
  final WeatherInfo? weather;
  final String error;
  const _WeatherCard({required this.weather, required this.error});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (weather == null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spaceMd),
          child: Row(
            children: [
              Icon(Icons.cloud_off, color: theme.colorScheme.error),
              const SizedBox(width: AppTheme.spaceMd),
              Expanded(
                  child: Text(error.isEmpty
                      ? 'Clima indisponível.'
                      : error)),
            ],
          ),
        ),
      );
    }

    final w = weather!;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(w.icon, size: 48, color: theme.colorScheme.primary),
                const SizedBox(width: AppTheme.spaceMd),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${w.temperature.round()}°C',
                        style: theme.textTheme.headlineMedium
                            ?.copyWith(fontWeight: FontWeight.bold)),
                    Text(w.description, style: theme.textTheme.bodyMedium),
                  ],
                ),
                const Spacer(),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Icon(Icons.air,
                        size: 18, color: theme.colorScheme.onSurfaceVariant),
                    Text('${w.windSpeed.round()} km/h',
                        style: theme.textTheme.bodySmall),
                  ],
                ),
              ],
            ),
            if (w.advisory != null) ...[
              const SizedBox(height: AppTheme.spaceMd),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppTheme.spaceSm),
                decoration: BoxDecoration(
                  color: theme.colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                ),
                child: Text(w.advisory!,
                    style: TextStyle(
                        color: theme.colorScheme.onErrorContainer,
                        fontWeight: FontWeight.w600)),
              ),
            ],
            if (w.hourly.isNotEmpty) ...[
              const SizedBox(height: AppTheme.spaceMd),
              Text('Próximas horas',
                  style: theme.textTheme.labelLarge
                      ?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: AppTheme.spaceSm),
              SizedBox(
                height: 92,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: w.hourly.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(width: AppTheme.spaceMd),
                  itemBuilder: (_, i) {
                    final h = w.hourly[i];
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('${h.time.hour}h',
                            style: theme.textTheme.bodySmall),
                        const SizedBox(height: 4),
                        Icon(weatherIcon(h.weatherCode),
                            color: theme.colorScheme.primary),
                        const SizedBox(height: 4),
                        Text('${h.temperature.round()}°'),
                        if (h.precipitationProbability >= 30)
                          Text('${h.precipitationProbability}%',
                              style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.tertiary)),
                      ],
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AlertCard extends StatelessWidget {
  final ({String type, String title, String description}) alert;
  const _AlertCard({required this.alert});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (icon, color) = switch (alert.type) {
      'seguranca' => (Icons.shield_outlined, theme.colorScheme.error),
      'promocao' => (Icons.local_offer_outlined, theme.colorScheme.tertiary),
      _ => (Icons.lightbulb_outline, theme.colorScheme.primary),
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spaceMd),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: color.withValues(alpha: 0.15),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: AppTheme.spaceMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(alert.title,
                      style: theme.textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 2),
                  Text(alert.description,
                      style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AiTag extends StatelessWidget {
  const _AiTag();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: theme.colorScheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.auto_awesome,
              size: 12, color: theme.colorScheme.onTertiaryContainer),
          const SizedBox(width: 4),
          Text('IA',
              style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onTertiaryContainer,
                  fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
