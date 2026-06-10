import 'package:flutter/foundation.dart';
import '../models/weather_info.dart';
import '../services/ai_service.dart';
import '../services/weather_service.dart';

enum AlertsStatus { idle, loading, ready, error }

/// Aba Alertas: clima real (Open-Meteo) + alertas contextuais por IA.
class AlertsProvider extends ChangeNotifier {
  final _weather = WeatherService();
  final _ai = AiService();

  AlertsStatus _status = AlertsStatus.idle;
  WeatherInfo? _weatherInfo;
  String _weatherError = '';

  List<({String type, String title, String description})> _alerts = [];
  bool _aiUnavailable = false;

  AlertsStatus get status => _status;
  WeatherInfo? get weather => _weatherInfo;
  String get weatherError => _weatherError;
  List<({String type, String title, String description})> get alerts => _alerts;
  bool get aiUnavailable => _aiUnavailable;

  Future<void> load({required double lat, required double lon}) async {
    _status = AlertsStatus.loading;
    _weatherError = '';
    notifyListeners();

    // Clima real (independente da IA)
    try {
      _weatherInfo = await _weather.fetch(lat: lat, lon: lon);
    } catch (_) {
      _weatherError = 'Não foi possível carregar o clima agora.';
    }

    // Alertas por IA com fallback estático
    try {
      _alerts = await _ai.contextualAlerts(lat: lat, lon: lon);
      _aiUnavailable = _alerts.isEmpty;
      if (_alerts.isEmpty) _alerts = _fallbackAlerts();
    } catch (_) {
      _aiUnavailable = true;
      _alerts = _fallbackAlerts();
    }

    _status = AlertsStatus.ready;
    notifyListeners();
  }

  List<({String type, String title, String description})> _fallbackAlerts() {
    final hour = DateTime.now().hour;
    final isNight = hour >= 19 || hour < 6;
    return [
      (
        type: 'seguranca',
        title: isNight ? 'Atenção no período noturno' : 'Dica de segurança',
        description: isNight
            ? 'Prefira vias movimentadas e bem iluminadas e evite exibir objetos de valor.'
            : 'Mantenha-se atento aos arredores e confira a rota antes de sair.',
      ),
      (
        type: 'dica',
        title: 'Planeje seu trajeto',
        description:
            'Use a aba Mapa para calcular rotas e ver alternativas antes de ir.',
      ),
      (
        type: 'promocao',
        title: 'Explore lugares próximos',
        description:
            'Confira cafés e restaurantes por perto na aba Mapa — muitos têm promoções em horários alternativos.',
      ),
    ];
  }
}
