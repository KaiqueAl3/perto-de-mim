import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import '../models/chat_message.dart';
import '../models/place.dart';

class AiService {
  // OpenRouter: proxy gratuito com acesso a vários modelos via formato OpenAI.
  static const _apiUrl = 'https://openrouter.ai/api/v1/chat/completions';
  static const _model = 'google/gemini-2.0-flash-exp:free';
  static const _timeout = Duration(seconds: 30);

  String get _apiKey => dotenv.env['OPENROUTER_API_KEY'] ?? '';
  bool get hasKey => _apiKey.isNotEmpty && !_apiKey.contains('xxxx');

  // ── Cliente OpenAI-compatível ──────────────────────────────────────────────
  Future<String> _call(
    List<Map<String, String>> messages, {
    bool jsonMode = false,
    int maxTokens = 800,
    double temperature = 0.5,
  }) async {
    if (_apiKey.isEmpty) {
      throw Exception(
          'OPENROUTER_API_KEY não configurada. Edite o arquivo .env.');
    }

    final body = <String, dynamic>{
      'model': _model,
      'messages': messages,
      'max_tokens': maxTokens,
      'temperature': temperature,
      if (jsonMode) 'response_format': {'type': 'json_object'},
    };

    final response = await http
        .post(
          Uri.parse(_apiUrl),
          headers: {
            'Authorization': 'Bearer $_apiKey',
            'Content-Type': 'application/json',
            'HTTP-Referer': 'https://pertodebim.app',
            'X-Title': 'PertoDeMim',
          },
          body: jsonEncode(body),
        )
        .timeout(_timeout);

    if (response.statusCode != 200) {
      String msg = 'Código ${response.statusCode}';
      try {
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        final obj = decoded is List ? decoded.first : decoded;
        msg = (obj['error']?['message'] ?? msg).toString();
      } catch (_) {}
      throw Exception('Erro da IA: $msg');
    }

    final data =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final raw = data['choices'][0]['message']['content'] as String;
    return raw
        .replaceAll(RegExp(r'```json\s*'), '')
        .replaceAll(RegExp(r'```\s*'), '')
        .trim();
  }

  Map<String, dynamic> _parseJson(String content) =>
      jsonDecode(content) as Map<String, dynamic>;

  String get _timeStr {
    final n = DateTime.now();
    return '${n.hour.toString().padLeft(2, '0')}:${n.minute.toString().padLeft(2, '0')}';
  }

  // ── 1. Recomendações personalizadas (aba Explorar) ─────────────────────────
  Future<({List<Place> recommendations, String summary})> getRecommendations({
    required double lat,
    required double lon,
    required String category,
    required String budget,
    required String userContext,
    required List<Place> places,
    required bool hasRealPlaces,
  }) async {
    if (hasRealPlaces) {
      final shortlist = places.take(15).toList();
      final compact = [
        for (var i = 0; i < shortlist.length; i++)
          {
            'i': i,
            'n': shortlist[i].name,
            'd': shortlist[i].distanceMeters.round()
          }
      ];

      const system =
          'Você recomenda lugares. Escolha e ordene os melhores da lista para o '
          'pedido, considerando distância, orçamento, contexto e horário. '
          'Responda só JSON: {"r":[{"i":indice,"m":"motivo em 1 frase"}],"s":"resumo curto"}.';
      final user = {
        'cat': category,
        'orc': budget,
        'ctx': userContext,
        'hora': _timeStr,
        'lugares': compact,
      };

      final content = await _call([
        {'role': 'system', 'content': system},
        {'role': 'user', 'content': jsonEncode(user)},
      ], jsonMode: true, maxTokens: 700);

      final parsed = _parseJson(content);
      final recs = <Place>[];
      for (final item in (parsed['r'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()) {
        final i = (item['i'] as num?)?.toInt();
        if (i == null || i < 0 || i >= shortlist.length) continue;
        recs.add(shortlist[i].withReason(item['m'] as String? ?? ''));
      }
      return (
        recommendations: recs,
        summary: parsed['s'] as String? ?? 'Veja suas recomendações:',
      );
    }

    const system =
        'Nenhum lugar real foi encontrado. Sugira de 3 a 6 tipos de lugar úteis '
        'para o pedido. Responda só JSON: {"r":[{"n":"nome/tipo","c":"categoria","m":"motivo"}],"s":"resumo"}.';
    final user = {
      'cat': category,
      'orc': budget,
      'ctx': userContext,
      'hora': _timeStr
    };
    final content = await _call([
      {'role': 'system', 'content': system},
      {'role': 'user', 'content': jsonEncode(user)},
    ], jsonMode: true, maxTokens: 600);

    final parsed = _parseJson(content);
    final recs = (parsed['r'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map((j) => Place(
              name: j['n'] as String? ?? 'Sugestão',
              category: j['c'] as String? ?? category,
              latitude: lat,
              longitude: lon,
              distanceMeters: 0,
              reason: j['m'] as String?,
            ))
        .toList();
    return (
      recommendations: recs,
      summary: parsed['s'] as String? ?? 'Sugestões para a região:',
    );
  }

  // ── 2. Sugestões de atividades por contexto (aba Explorar) ─────────────────
  Future<List<({String title, String description})>> suggestActivities({
    required double lat,
    required double lon,
    required String userContext,
  }) async {
    const system =
        'Sugira de 3 a 5 atividades para fazer agora perto do usuário, conforme '
        'horário e contexto. Só JSON: {"a":[{"t":"título","d":"descrição curta"}]}.';
    final user = {
      'hora': _timeStr,
      'ctx': userContext.isEmpty ? '-' : userContext
    };

    final content = await _call([
      {'role': 'system', 'content': system},
      {'role': 'user', 'content': jsonEncode(user)},
    ], jsonMode: true, maxTokens: 500);

    final parsed = _parseJson(content);
    return (parsed['a'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map((s) => (
              title: s['t'] as String? ?? 'Sugestão',
              description: s['d'] as String? ?? '',
            ))
        .toList();
  }

  // ── 3. Análise de sentimento de avaliações (aba Explorar) ──────────────────
  Future<({String summary, List<String> pros, List<String> cons})>
      analyzeReviews({
    required String placeName,
    required List<String> reviews,
  }) async {
    const system =
        'Analise o sentimento das avaliações e resuma honestamente. '
        'Só JSON: {"resumo":"1 frase com o sentimento geral","pros":["",""],"contras":["",""]}.';
    final user = {'lugar': placeName, 'avaliacoes': reviews};

    final content = await _call([
      {'role': 'system', 'content': system},
      {'role': 'user', 'content': jsonEncode(user)},
    ], jsonMode: true, maxTokens: 400);

    final parsed = _parseJson(content);
    return (
      summary: parsed['resumo'] as String? ?? '',
      pros: (parsed['pros'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      cons: (parsed['contras'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
    );
  }

  // ── 4. Alertas contextuais (aba Alertas) ───────────────────────────────────
  Future<List<({String type, String title, String description})>>
      contextualAlerts({
    required double lat,
    required double lon,
  }) async {
    const system =
        'Gere de 3 a 4 alertas (SUGESTÕES por IA, não dados ao vivo) conforme '
        'horário/região. Só JSON: {"al":[{"tipo":"seguranca|promocao|dica","t":"título","d":"descrição"}]}.';
    final user = {'hora': _timeStr};

    final content = await _call([
      {'role': 'system', 'content': system},
      {'role': 'user', 'content': jsonEncode(user)},
    ], jsonMode: true, maxTokens: 450);

    final parsed = _parseJson(content);
    return (parsed['al'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map((a) => (
              type: a['tipo'] as String? ?? 'dica',
              title: a['t'] as String? ?? 'Alerta',
              description: a['d'] as String? ?? '',
            ))
        .toList();
  }

  // ── 5. Previsão de melhores horários/lugares (aba Histórico) ───────────────
  Future<String> predictBestTimes({required String historySummary}) async {
    const system =
        'Analise os padrões e sugira melhores horários/lugares para hoje em '
        '2-3 frases, em português, tom amigável.';
    return _call([
      {'role': 'system', 'content': system},
      {'role': 'user', 'content': historySummary},
    ], maxTokens: 250);
  }

  // ── 6. Assistente de chat contextual (aba Assistente) ──────────────────────
  Future<String> chat({
    required List<ChatMessage> history,
    required String locationContext,
  }) async {
    final system =
        'Você é o assistente do app PertoDeMim (lugares, rotas e recomendações '
        'locais). Seja útil e conciso, em português. Horários são estimativas, '
        'não trânsito ao vivo. Contexto: $locationContext';

    final clean = history.where((m) => !m.isError).toList();
    final recent =
        clean.length > 8 ? clean.sublist(clean.length - 8) : clean;

    final messages = <Map<String, String>>[
      {'role': 'system', 'content': system},
      ...recent.map((m) => m.toApiMessage()),
    ];

    return _call(messages, maxTokens: 500);
  }
}
