import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/check_in.dart';
import '../../models/place.dart';
import '../../providers/history_provider.dart';
import '../../providers/map_provider.dart';
import '../../services/overpass_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/location_gate.dart';
import '../../widgets/map_view.dart';

class MapTab extends StatefulWidget {
  const MapTab({super.key});

  @override
  State<MapTab> createState() => _MapTabState();
}

class _MapTabState extends State<MapTab> {
  final _mapController = MapController();
  bool _mapReady = false;
  bool _initialLoadDone = false;

  void _ensureInitialLoad(Position pos) {
    if (_initialLoadDone) return;
    _initialLoadDone = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MapProvider>().loadPlaces(
            lat: pos.latitude,
            lon: pos.longitude,
          );
    });
  }

  void _recenter(Position pos) {
    if (_mapReady) {
      _mapController.move(LatLng(pos.latitude, pos.longitude), 15);
    }
  }

  void _focus(double lat, double lon, [double zoom = 16]) {
    if (_mapReady) _mapController.move(LatLng(lat, lon), zoom);
  }

  // ── Marcadores ─────────────────────────────────────────────────────────────
  List<Marker> _markers(Position pos, MapProvider map) {
    final theme = Theme.of(context);
    final markers = <Marker>[
      Marker(
        point: LatLng(pos.latitude, pos.longitude),
        width: 44,
        height: 44,
        child: _UserDot(color: theme.colorScheme.primary),
      ),
    ];

    for (final p in map.places) {
      if (!p.hasValidLocation) continue;
      final selected = identical(p, map.selected);
      markers.add(Marker(
        point: LatLng(p.latitude, p.longitude),
        width: selected ? 46 : 38,
        height: selected ? 46 : 38,
        child: GestureDetector(
          onTap: () {
            map.selectPlace(p);
            _focus(p.latitude, p.longitude);
            _showPlaceSheet(p, pos);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            decoration: BoxDecoration(
              color: selected
                  ? theme.colorScheme.tertiary
                  : theme.colorScheme.secondary,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    blurRadius: selected ? 8 : 3),
              ],
            ),
            child: Icon(p.icon, color: Colors.white, size: selected ? 22 : 18),
          ),
        ),
      ));
    }
    return markers;
  }

  List<Polyline> _polylines(MapProvider map) {
    final theme = Theme.of(context);
    final lines = <Polyline>[];
    for (var i = 0; i < map.routes.length; i++) {
      final active = i == map.routeIndex;
      lines.add(Polyline(
        points: map.routes[i].points,
        strokeWidth: active ? 6 : 4,
        color: active
            ? theme.colorScheme.primary
            : theme.colorScheme.outline.withValues(alpha: 0.5),
      ));
    }
    return lines;
  }

  // ── Bottom sheet do lugar ───────────────────────────────────────────────────
  void _showPlaceSheet(Place place, Position pos) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        return Padding(
          padding: const EdgeInsets.fromLTRB(
              AppTheme.spaceLg, 0, AppTheme.spaceLg, AppTheme.spaceLg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: theme.colorScheme.secondaryContainer,
                    child: Icon(place.icon,
                        color: theme.colorScheme.onSecondaryContainer),
                  ),
                  const SizedBox(width: AppTheme.spaceMd),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(place.name,
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold)),
                        Text('${place.category} • ${place.formattedDistance}',
                            style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.spaceLg),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        context.read<MapProvider>().loadRoute(
                              origin: LatLng(pos.latitude, pos.longitude),
                              destination: place,
                            );
                      },
                      icon: const Icon(Icons.directions),
                      label: const Text('Rota'),
                    ),
                  ),
                  const SizedBox(width: AppTheme.spaceMd),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        context.read<HistoryProvider>().addCheckIn(CheckIn(
                              name: place.name,
                              latitude: place.latitude,
                              longitude: place.longitude,
                            ));
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                              content: Text('Check-in em ${place.name} salvo!')),
                        );
                      },
                      icon: const Icon(Icons.add_location_alt),
                      label: const Text('Check-in'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.spaceSm),
              // FEATURE: abre rota no Google Maps em nova aba/app externo.
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _openGoogleMapsRoute(place),
                  icon: const Icon(Icons.navigation_outlined),
                  label: const Text('Traçar Rota no Google Maps'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // FEATURE: URL dinâmica de navegação do Google Maps com as coords do local.
  Future<void> _openGoogleMapsRoute(Place place) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=${place.latitude},${place.longitude}',
    );
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível abrir o Google Maps.')),
        );
      }
    }
  }

  String _timeAdvice() {
    final h = DateTime.now().hour;
    final peak = (h >= 7 && h <= 9) || (h >= 17 && h <= 19);
    return peak
        ? 'Horário de pico — o trajeto pode demorar mais que o estimado.'
        : 'Fora do horário de pico — bom momento para ir agora.';
  }

  @override
  Widget build(BuildContext context) {
    return LocationGate(
      builder: (context, pos) {
        _ensureInitialLoad(pos);
        final theme = Theme.of(context);

        return Consumer<MapProvider>(
          builder: (context, map, _) {
            return Stack(
              children: [
                MapView(
                  controller: _mapController,
                  center: LatLng(pos.latitude, pos.longitude),
                  zoom: 15,
                  markers: _markers(pos, map),
                  polylines: _polylines(map),
                  onMapReady: () => setState(() => _mapReady = true),
                  onTap: () => map.selectPlace(null),
                ),

                // Busca livre + chips de categoria no topo
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: SafeArea(
                    bottom: false,
                    child: Column(
                      children: [
                        _SearchBar(
                          onSubmit: (term) {
                            if (term.trim().isEmpty) return;
                            map.clearRoute();
                            map.searchByText(
                              lat: pos.latitude,
                              lon: pos.longitude,
                              term: term,
                            );
                          },
                        ),
                        _CategoryChips(
                          selected: map.searchTerm == null ? map.category : '',
                          loading: map.placesStatus == LoadStatus.loading,
                          onSelected: (cat) {
                            map.clearRoute();
                            map.loadPlaces(
                              lat: pos.latitude,
                              lon: pos.longitude,
                              category: cat,
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),

                // Indicador de carregamento dos POIs
                if (map.placesStatus == LoadStatus.loading)
                  Positioned(
                    top: MediaQuery.of(context).padding.top + 124,
                    left: 0,
                    right: 0,
                    child: const Center(
                      child: Card(
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2)),
                              SizedBox(width: 10),
                              Text('Buscando lugares...'),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                if (map.placesStatus == LoadStatus.empty)
                  Positioned(
                    top: MediaQuery.of(context).padding.top + 124,
                    left: 24,
                    right: 24,
                    child: Card(
                      color: theme.colorScheme.secondaryContainer,
                      child: const Padding(
                        padding: EdgeInsets.all(12),
                        child: Text(
                            'Nenhum lugar dessa categoria por perto. Tente outra categoria.',
                            textAlign: TextAlign.center),
                      ),
                    ),
                  ),

                // Botão recentralizar
                Positioned(
                  right: AppTheme.spaceMd,
                  bottom: map.routeStatus == LoadStatus.idle
                      ? AppTheme.spaceLg
                      : 210,
                  child: FloatingActionButton.small(
                    heroTag: 'recenter',
                    onPressed: () => _recenter(pos),
                    child: const Icon(Icons.my_location),
                  ),
                ),

                // Painel de rota
                if (map.routeStatus != LoadStatus.idle)
                  Positioned(
                    left: AppTheme.spaceMd,
                    right: AppTheme.spaceMd,
                    bottom: AppTheme.spaceMd,
                    child: _RoutePanel(
                      map: map,
                      timeAdvice: _timeAdvice(),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}

class _UserDot extends StatelessWidget {
  final Color color;
  const _UserDot({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 6),
        ],
      ),
      child: const Icon(Icons.person, color: Colors.white, size: 22),
    );
  }
}

/// FIX (busca livre): campo de texto para buscar por nome (ex.: "churrascaria").
/// Responsivo: ocupa a largura disponível com margens fixas.
class _SearchBar extends StatefulWidget {
  final ValueChanged<String> onSubmit;
  const _SearchBar({required this.onSubmit});

  @override
  State<_SearchBar> createState() => _SearchBarState();
}

class _SearchBarState extends State<_SearchBar> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    widget.onSubmit(_ctrl.text);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppTheme.spaceMd, AppTheme.spaceSm, AppTheme.spaceMd, 0),
      child: Material(
        elevation: 3,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        child: TextField(
          controller: _ctrl,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _submit(),
          decoration: InputDecoration(
            hintText: 'Buscar lugar (ex.: churrascaria)',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: IconButton(
              icon: const Icon(Icons.arrow_forward),
              onPressed: _submit,
            ),
            filled: true,
            fillColor: theme.colorScheme.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusLg),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(vertical: 4),
          ),
        ),
      ),
    );
  }
}

class _CategoryChips extends StatelessWidget {
  final String selected;
  final bool loading;
  final ValueChanged<String> onSelected;

  const _CategoryChips({
    required this.selected,
    required this.loading,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppTheme.spaceMd),
        children: [
          for (final cat in OverpassService.mapCategories)
            Padding(
              padding: const EdgeInsets.only(right: AppTheme.spaceSm, top: 8),
              child: ChoiceChip(
                avatar: Icon(iconForCategory(cat), size: 16),
                label: Text(cat),
                selected: cat == selected,
                onSelected: loading ? null : (_) => onSelected(cat),
              ),
            ),
        ],
      ),
    );
  }
}

class _RoutePanel extends StatelessWidget {
  final MapProvider map;
  final String timeAdvice;
  const _RoutePanel({required this.map, required this.timeAdvice});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // RESPONSIVIDADE: limita a altura e rola o conteúdo para nunca estourar
    // em telas pequenas (antes podia transbordar atrás da barra de navegação).
    return Card(
      elevation: 4,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.4,
        ),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(AppTheme.spaceMd),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            Row(
              children: [
                Icon(Icons.directions, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Rota até ${map.routeDestination?.name ?? "destino"}',
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  visualDensity: VisualDensity.compact,
                  onPressed: () => map.clearRoute(),
                ),
              ],
            ),
            if (map.routeStatus == LoadStatus.loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Row(children: [
                  SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2)),
                  SizedBox(width: 10),
                  Text('Calculando rotas...'),
                ]),
              )
            else if (map.routeStatus == LoadStatus.error)
              Text('Não foi possível calcular a rota.',
                  style: TextStyle(color: theme.colorScheme.error))
            else if (map.activeRoute != null) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  _Metric(
                      icon: Icons.straighten,
                      value: map.activeRoute!.formattedDistance),
                  const SizedBox(width: AppTheme.spaceLg),
                  _Metric(
                      icon: Icons.schedule,
                      value: map.activeRoute!.formattedDuration),
                ],
              ),
              if (map.routes.length > 1) ...[
                const SizedBox(height: AppTheme.spaceSm),
                Wrap(
                  spacing: 8,
                  children: [
                    for (var i = 0; i < map.routes.length; i++)
                      ChoiceChip(
                        label: Text(i == 0
                            ? 'Principal'
                            : 'Alternativa $i'),
                        selected: i == map.routeIndex,
                        onSelected: (_) => map.selectRoute(i),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: AppTheme.spaceSm),
              Container(
                padding: const EdgeInsets.all(AppTheme.spaceSm),
                decoration: BoxDecoration(
                  color: theme.colorScheme.tertiaryContainer,
                  borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.lightbulb_outline,
                        size: 16,
                        color: theme.colorScheme.onTertiaryContainer),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Sugestão de horário (estimativa, não trânsito ao vivo): $timeAdvice',
                        style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onTertiaryContainer),
                      ),
                    ),
                  ],
                ),
              ),
            ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  final IconData icon;
  final String value;
  const _Metric({required this.icon, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(icon, size: 18, color: theme.colorScheme.primary),
        const SizedBox(width: 4),
        Text(value,
            style: theme.textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.bold)),
      ],
    );
  }
}
