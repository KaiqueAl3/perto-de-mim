import 'package:flutter/foundation.dart';
import '../models/place.dart';
import '../services/ai_service.dart';
import '../services/overpass_service.dart';

enum ExploreStatus { idle, searching, success, error }

/// Aba Explorar: recomendações personalizadas, atividades por contexto e
/// análise de avaliações. Todas as chamadas de IA têm fallback.
class ExploreProvider extends ChangeNotifier {
  final _overpass = OverpassService();
  final _ai = AiService();

  ExploreStatus _status = ExploreStatus.idle;
  List<Place> _recommendations = [];
  String _summary = '';
  String _error = '';
  bool _usingFallback = false;

  // Atividades
  List<({String title, String description})> _activities = [];
  bool _loadingActivities = false;

  ExploreStatus get status => _status;
  List<Place> get recommendations => _recommendations;
  String get summary => _summary;
  String get error => _error;
  bool get usingFallback => _usingFallback;
  List<({String title, String description})> get activities => _activities;
  bool get loadingActivities => _loadingActivities;

  Future<void> search({
    required double lat,
    required double lon,
    required String category,
    required int radiusMeters,
    required String userContext,
    required String budget,
  }) async {
    _status = ExploreStatus.searching;
    _recommendations = [];
    _summary = '';
    _usingFallback = false;
    notifyListeners();

    // 1. POIs reais
    List<Place> raw = [];
    try {
      raw = await _overpass.searchPlaces(
        lat: lat,
        lon: lon,
        category: category,
        radiusMeters: radiusMeters,
      );
    } catch (_) {
      raw = [];
    }
    final hasReal = raw.isNotEmpty;

    // 2. IA
    try {
      final result = await _ai.getRecommendations(
        lat: lat,
        lon: lon,
        category: category,
        budget: budget,
        userContext: userContext,
        places: raw,
        hasRealPlaces: hasReal,
      );
      if (result.recommendations.isNotEmpty) {
        _recommendations = result.recommendations;
        _summary = result.summary;
        _usingFallback = false;
        _status = ExploreStatus.success;
        notifyListeners();
        return;
      }
    } catch (_) {
      // cai no fallback
    }

    // 3. Fallback local
    if (hasReal) {
      _recommendations = raw.take(15).map((p) {
        final reason = p.distanceMeters < 800
            ? 'Bem pertinho de você (${p.formattedDistance}), ótima opção a pé.'
            : 'A ${p.formattedDistance} — dentro do seu raio de busca.';
        return p.withReason(reason);
      }).toList();
      _summary =
          'Lugares reais próximos, ordenados por distância (modo offline da IA).';
      _usingFallback = true;
      _status = ExploreStatus.success;
    } else {
      _error =
          'Nada encontrado nesse raio e a IA não respondeu. Aumente o raio ou troque a categoria.';
      _status = ExploreStatus.error;
    }
    notifyListeners();
  }

  Future<void> loadActivities({
    required double lat,
    required double lon,
    required String userContext,
  }) async {
    _loadingActivities = true;
    notifyListeners();
    try {
      _activities = await _ai.suggestActivities(
        lat: lat,
        lon: lon,
        userContext: userContext,
      );
    } catch (_) {
      _activities = [
        (
          title: 'Explore o que está aberto agora',
          description:
              'Use a aba Mapa para ver lugares próximos por categoria e calcular rotas.'
        ),
      ];
    }
    _loadingActivities = false;
    notifyListeners();
  }

  /// Análise de avaliações via IA (com fallback simples).
  Future<({String summary, List<String> pros, List<String> cons})>
      analyzeReviews(String placeName, List<String> reviews) async {
    try {
      return await _ai.analyzeReviews(placeName: placeName, reviews: reviews);
    } catch (_) {
      return (
        summary:
            'Não foi possível analisar com IA agora. Suas avaliações foram registradas.',
        pros: const <String>[],
        cons: const <String>[],
      );
    }
  }
}
