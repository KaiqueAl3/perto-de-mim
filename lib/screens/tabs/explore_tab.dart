import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import '../../models/place.dart';
import '../../providers/explore_provider.dart';
import '../../services/overpass_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/location_gate.dart';
import '../../widgets/place_card.dart';
import '../../widgets/states.dart';

class ExploreTab extends StatefulWidget {
  const ExploreTab({super.key});

  @override
  State<ExploreTab> createState() => _ExploreTabState();
}

class _ExploreTabState extends State<ExploreTab> {
  String _category = OverpassService.mapCategories.first;
  String _budget = '\$\$';
  double _radius = 3000; // FEATURE: alinhado ao raio ampliado (até 10 km)
  final _contextCtrl = TextEditingController();

  static const _budgets = ['\$', '\$\$', '\$\$\$'];

  @override
  void dispose() {
    _contextCtrl.dispose();
    super.dispose();
  }

  String get _radiusLabel => _radius < 1000
      ? '${_radius.round()} m'
      : '${(_radius / 1000).toStringAsFixed(1)} km';

  void _search(Position pos) {
    FocusScope.of(context).unfocus();
    context.read<ExploreProvider>().search(
          lat: pos.latitude,
          lon: pos.longitude,
          category: _category,
          radiusMeters: _radius.round(),
          userContext: _contextCtrl.text.trim().isEmpty
              ? 'Sem preferências específicas'
              : _contextCtrl.text.trim(),
          budget: _budget,
        );
  }

  void _activities(Position pos) {
    context.read<ExploreProvider>().loadActivities(
          lat: pos.latitude,
          lon: pos.longitude,
          userContext: _contextCtrl.text.trim(),
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Explorar'),
        centerTitle: true,
      ),
      body: LocationGate(
        builder: (context, pos) {
          final theme = Theme.of(context);
          return Consumer<ExploreProvider>(
            builder: (context, explore, _) {
              return ListView(
                padding: const EdgeInsets.all(AppTheme.spaceMd),
                children: [
                  // ── Formulário ──────────────────────────────────────────
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppTheme.spaceMd),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _label('Categoria', theme),
                          const SizedBox(height: AppTheme.spaceSm),
                          Wrap(
                            spacing: AppTheme.spaceSm,
                            runSpacing: AppTheme.spaceSm,
                            children: [
                              for (final cat in OverpassService.mapCategories)
                                FilterChip(
                                  avatar: Icon(iconForCategory(cat), size: 16),
                                  label: Text(cat),
                                  selected: cat == _category,
                                  onSelected: (_) =>
                                      setState(() => _category = cat),
                                ),
                            ],
                          ),
                          const SizedBox(height: AppTheme.spaceMd),
                          _label('Raio: $_radiusLabel', theme),
                          Slider(
                            value: _radius,
                            min: 500,
                            max: 10000, // FEATURE: raio até 10 km
                            divisions: 19,
                            label: _radiusLabel,
                            onChanged: (v) => setState(() => _radius = v),
                          ),
                          _label('Orçamento', theme),
                          const SizedBox(height: AppTheme.spaceSm),
                          Row(
                            children: [
                              for (final b in _budgets)
                                Padding(
                                  padding: const EdgeInsets.only(
                                      right: AppTheme.spaceSm),
                                  child: ChoiceChip(
                                    label: Text(b,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold)),
                                    selected: b == _budget,
                                    onSelected: (_) =>
                                        setState(() => _budget = b),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: AppTheme.spaceMd),
                          TextField(
                            controller: _contextCtrl,
                            maxLines: 2,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: const InputDecoration(
                              hintText:
                                  'Contexto: ex. lugar tranquilo pra trabalhar...',
                            ),
                          ),
                          const SizedBox(height: AppTheme.spaceMd),
                          Row(
                            children: [
                              Expanded(
                                child: FilledButton.icon(
                                  onPressed:
                                      explore.status == ExploreStatus.searching
                                          ? null
                                          : () => _search(pos),
                                  icon: const Icon(Icons.auto_awesome),
                                  label: const Text('Buscar com IA'),
                                ),
                              ),
                              const SizedBox(width: AppTheme.spaceSm),
                              OutlinedButton.icon(
                                onPressed: explore.loadingActivities
                                    ? null
                                    : () => _activities(pos),
                                icon: const Icon(Icons.tips_and_updates),
                                label: const Text('O que fazer'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  // ── Sugestões de atividade ──────────────────────────────
                  if (explore.loadingActivities)
                    const Padding(
                      padding: EdgeInsets.all(AppTheme.spaceMd),
                      child: LoadingState(message: 'Gerando sugestões...'),
                    )
                  else if (explore.activities.isNotEmpty) ...[
                    const SizedBox(height: AppTheme.spaceMd),
                    _label('Sugestões de atividade (IA)', theme),
                    const SizedBox(height: AppTheme.spaceSm),
                    for (final a in explore.activities)
                      Card(
                        child: ListTile(
                          leading: Icon(Icons.tips_and_updates,
                              color: theme.colorScheme.tertiary),
                          title: Text(a.title),
                          subtitle: Text(a.description),
                        ),
                      ),
                  ],

                  const SizedBox(height: AppTheme.spaceMd),

                  // ── Resultados ──────────────────────────────────────────
                  _buildResults(context, explore),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildResults(BuildContext context, ExploreProvider explore) {
    final theme = Theme.of(context);
    switch (explore.status) {
      case ExploreStatus.idle:
        return const EmptyState(
          icon: Icons.auto_awesome,
          title: 'Recomendações personalizadas',
          message:
              'Preencha o que procura acima e toque em "Buscar com IA" para receber sugestões reais perto de você.',
        );
      case ExploreStatus.searching:
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 40),
          child: LoadingState(message: 'Consultando lugares e IA...'),
        );
      case ExploreStatus.error:
        return ErrorStateView(message: explore.error);
      case ExploreStatus.success:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (explore.summary.isNotEmpty)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: AppTheme.spaceSm),
                padding: const EdgeInsets.all(AppTheme.spaceMd),
                decoration: BoxDecoration(
                  color: explore.usingFallback
                      ? theme.colorScheme.tertiaryContainer
                      : theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                child: Row(
                  children: [
                    Icon(
                        explore.usingFallback
                            ? Icons.map_outlined
                            : Icons.auto_awesome,
                        size: 16,
                        color: explore.usingFallback
                            ? theme.colorScheme.tertiary
                            : theme.colorScheme.primary),
                    const SizedBox(width: 8),
                    Expanded(child: Text(explore.summary)),
                  ],
                ),
              ),
            for (var i = 0; i < explore.recommendations.length; i++)
              PlaceCard(
                place: explore.recommendations[i],
                index: i,
                isSelected: false,
                onTap: () => _openReviewDialog(explore.recommendations[i]),
              ),
          ],
        );
    }
  }

  // ── Análise de avaliações ───────────────────────────────────────────────────
  void _openReviewDialog(Place place) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Avaliar ${place.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
                'Escreva uma avaliação curta. A IA analisa prós e contras.'),
            const SizedBox(height: AppTheme.spaceMd),
            TextField(
              controller: ctrl,
              maxLines: 3,
              decoration: const InputDecoration(
                  hintText: 'Ex: comida ótima, mas demorou para atender...'),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar')),
          FilledButton(
            onPressed: () async {
              final text = ctrl.text.trim();
              Navigator.pop(ctx);
              if (text.isEmpty) return;
              _showReviewResult(place, text);
            },
            child: const Text('Analisar'),
          ),
        ],
      ),
    );
  }

  void _showReviewResult(Place place, String review) {
    showDialog(
      context: context,
      builder: (ctx) => FutureBuilder<
          ({String summary, List<String> pros, List<String> cons})>(
        future: context
            .read<ExploreProvider>()
            .analyzeReviews(place.name, [review]),
        builder: (ctx, snap) {
          final theme = Theme.of(ctx);
          if (!snap.hasData) {
            return const AlertDialog(
              content: SizedBox(
                  height: 90, child: LoadingState(message: 'Analisando...')),
            );
          }
          final r = snap.data!;
          return AlertDialog(
            title: Text(place.name),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(r.summary),
                  if (r.pros.isNotEmpty) ...[
                    const SizedBox(height: AppTheme.spaceSm),
                    Text('Prós',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.primary)),
                    for (final p in r.pros) Text('• $p'),
                  ],
                  if (r.cons.isNotEmpty) ...[
                    const SizedBox(height: AppTheme.spaceSm),
                    Text('Contras',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.error)),
                    for (final c in r.cons) Text('• $c'),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Fechar')),
            ],
          );
        },
      ),
    );
  }

  Widget _label(String text, ThemeData theme) => Text(
        text,
        style: theme.textTheme.labelLarge
            ?.copyWith(fontWeight: FontWeight.w700),
      );
}
