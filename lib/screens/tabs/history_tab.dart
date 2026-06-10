import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../../models/track.dart';
import '../../providers/history_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/map_view.dart';

class HistoryTab extends StatelessWidget {
  const HistoryTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Histórico'),
        centerTitle: true,
      ),
      body: Consumer<HistoryProvider>(
        builder: (context, history, _) {
          final theme = Theme.of(context);
          final checkIns = history.checkIns;
          final tracks = history.tracks;

          return ListView(
            padding: const EdgeInsets.all(AppTheme.spaceMd),
            children: [
              // ── Registro de trajeto ─────────────────────────────────────
              _RecordCard(history: history),

              const SizedBox(height: AppTheme.spaceMd),

              // ── Previsão por IA ─────────────────────────────────────────
              _PredictionCard(history: history),

              const SizedBox(height: AppTheme.spaceLg),

              // ── Check-ins ───────────────────────────────────────────────
              const _SectionTitle(
                  icon: Icons.add_location_alt, title: 'Check-ins'),
              const SizedBox(height: AppTheme.spaceSm),
              if (checkIns.isEmpty)
                const _EmptyHint(
                  icon: Icons.location_searching,
                  text:
                      'Você ainda não fez check-ins. Toque em "Check-in" ao abrir um lugar na aba Mapa.',
                )
              else
                for (var i = 0; i < checkIns.length; i++)
                  Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: theme.colorScheme.secondaryContainer,
                        child: Icon(Icons.place,
                            color: theme.colorScheme.onSecondaryContainer),
                      ),
                      title: Text(checkIns[i].name),
                      subtitle: Text(_formatDate(checkIns[i].time)),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => history.removeCheckIn(i),
                      ),
                    ),
                  ),

              const SizedBox(height: AppTheme.spaceLg),

              // ── Trajetos ────────────────────────────────────────────────
              const _SectionTitle(
                  icon: Icons.route, title: 'Trajetos percorridos'),
              const SizedBox(height: AppTheme.spaceSm),
              if (tracks.isEmpty)
                const _EmptyHint(
                  icon: Icons.timeline,
                  text:
                      'Nenhum trajeto registrado. Use "Iniciar registro" acima e ande um pouco para gravar seu caminho.',
                )
              else
                for (var i = 0; i < tracks.length; i++)
                  Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: theme.colorScheme.primaryContainer,
                        child: Icon(Icons.route,
                            color: theme.colorScheme.onPrimaryContainer),
                      ),
                      title: Text(
                          '${tracks[i].formattedDistance} • ${_formatDuration(tracks[i].duration)}'),
                      subtitle: Text(_formatDate(tracks[i].start)),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.map),
                            tooltip: 'Ver no mapa',
                            onPressed: () =>
                                _showTrack(context, tracks[i]),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => history.removeTrack(i),
                          ),
                        ],
                      ),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }

  void _showTrack(BuildContext context, Track track) {
    final theme = Theme.of(context);
    final center = track.points.isNotEmpty
        ? track.points[track.points.length ~/ 2]
        : const LatLng(-23.5505, -46.6333);

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        child: SizedBox(
          height: 400,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(AppTheme.spaceMd),
                child: Row(
                  children: [
                    Icon(Icons.route, color: theme.colorScheme.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${track.formattedDistance} • ${_formatDuration(track.duration)}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(AppTheme.radiusMd)),
                  child: MapView(
                    center: center,
                    zoom: 15,
                    polylines: [
                      Polyline(
                        points: track.points,
                        strokeWidth: 5,
                        color: theme.colorScheme.primary,
                      ),
                    ],
                    markers: [
                      if (track.points.isNotEmpty)
                        Marker(
                          point: track.points.first,
                          child: const Icon(Icons.trip_origin,
                              color: Colors.green),
                        ),
                      if (track.points.length > 1)
                        Marker(
                          point: track.points.last,
                          child: const Icon(Icons.flag, color: Colors.red),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _formatDate(DateTime d) {
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    final hh = d.hour.toString().padLeft(2, '0');
    final min = d.minute.toString().padLeft(2, '0');
    return '$dd/$mm às $hh:$min';
  }

  static String _formatDuration(Duration d) {
    if (d.inMinutes < 1) return '${d.inSeconds}s';
    if (d.inHours < 1) return '${d.inMinutes} min';
    return '${d.inHours}h ${d.inMinutes % 60}min';
  }
}

class _RecordCard extends StatelessWidget {
  final HistoryProvider history;
  const _RecordCard({required this.history});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final recording = history.recording;

    return Card(
      color: recording ? theme.colorScheme.errorContainer : null,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spaceMd),
        child: Row(
          children: [
            Icon(
              recording ? Icons.fiber_manual_record : Icons.route,
              color: recording
                  ? theme.colorScheme.error
                  : theme.colorScheme.primary,
            ),
            const SizedBox(width: AppTheme.spaceMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    recording ? 'Registrando trajeto...' : 'Registro de trajeto',
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    recording
                        ? '${history.currentPoints.length} pontos capturados'
                        : 'Grave o caminho que você percorrer',
                    style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            FilledButton.icon(
              onPressed: () => recording
                  ? history.stopRecording()
                  : history.startRecording(),
              icon: Icon(recording ? Icons.stop : Icons.play_arrow),
              label: Text(recording ? 'Parar' : 'Iniciar'),
              style: recording
                  ? FilledButton.styleFrom(
                      backgroundColor: theme.colorScheme.error)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _PredictionCard extends StatelessWidget {
  final HistoryProvider history;
  const _PredictionCard({required this.history});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.insights, color: theme.colorScheme.tertiary),
                const SizedBox(width: 8),
                Text('Previsão de melhores horários (IA)',
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: AppTheme.spaceSm),
            if (!history.hasHistory)
              Text(
                'Faça alguns check-ins e registre trajetos para a IA aprender seus padrões e sugerir horários.',
                style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant),
              )
            else if (history.loadingPrediction)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Row(children: [
                  SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2)),
                  SizedBox(width: 10),
                  Text('Analisando seu histórico...'),
                ]),
              )
            else if (history.prediction.isNotEmpty)
              Text(history.prediction,
                  style: theme.textTheme.bodyMedium)
            else
              const Text('Toque para gerar sugestões com base no seu histórico.'),
            if (history.hasHistory && !history.loadingPrediction) ...[
              const SizedBox(height: AppTheme.spaceSm),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.tonalIcon(
                  onPressed: () => history.loadPrediction(),
                  icon: const Icon(Icons.auto_awesome),
                  label: Text(history.prediction.isEmpty
                      ? 'Gerar previsão'
                      : 'Atualizar'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final IconData icon;
  final String title;
  const _SectionTitle({required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(icon, size: 20, color: theme.colorScheme.primary),
        const SizedBox(width: 8),
        Text(title,
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.bold)),
      ],
    );
  }
}

class _EmptyHint extends StatelessWidget {
  final IconData icon;
  final String text;
  const _EmptyHint({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppTheme.spaceMd),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      ),
      child: Row(
        children: [
          Icon(icon, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: AppTheme.spaceMd),
          Expanded(
            child: Text(text,
                style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant)),
          ),
        ],
      ),
    );
  }
}
