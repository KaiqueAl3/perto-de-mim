import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import '../models/check_in.dart';
import '../models/track.dart';
import '../services/ai_service.dart';
import '../services/storage_service.dart';

/// Aba Histórico: check-ins, registro de trajetos e previsão por IA.
class HistoryProvider extends ChangeNotifier {
  final StorageService _storage;
  final _ai = AiService();

  HistoryProvider(this._storage) {
    _checkIns = _storage.loadCheckIns();
    _tracks = _storage.loadTracks();
  }

  List<CheckIn> _checkIns = [];
  List<Track> _tracks = [];

  // Registro de trajeto ao vivo
  bool _recording = false;
  final List<LatLng> _currentPoints = [];
  DateTime? _recordStart;
  StreamSubscription<Position>? _sub;

  // Previsão IA
  String _prediction = '';
  bool _loadingPrediction = false;

  List<CheckIn> get checkIns => List.unmodifiable(_checkIns.reversed.toList());
  List<Track> get tracks => List.unmodifiable(_tracks.reversed.toList());
  bool get recording => _recording;
  List<LatLng> get currentPoints => List.unmodifiable(_currentPoints);
  String get prediction => _prediction;
  bool get loadingPrediction => _loadingPrediction;

  // ── Check-ins ──────────────────────────────────────────────────────────────
  Future<void> addCheckIn(CheckIn c) async {
    _checkIns.add(c);
    await _storage.saveCheckIns(_checkIns);
    notifyListeners();
  }

  Future<void> removeCheckIn(int reversedIndex) async {
    final realIndex = _checkIns.length - 1 - reversedIndex;
    if (realIndex >= 0 && realIndex < _checkIns.length) {
      _checkIns.removeAt(realIndex);
      await _storage.saveCheckIns(_checkIns);
      notifyListeners();
    }
  }

  // ── Registro de trajeto ──────────────────────────────────────────────────
  Future<void> startRecording() async {
    if (_recording) return;

    // BUG: gravar sem permissão travava o stream silenciosamente. Garantimos
    // permissão antes de iniciar e abortamos com segurança se negada.
    final perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied ||
        perm == LocationPermission.deniedForever) {
      final req = await Geolocator.requestPermission();
      if (req == LocationPermission.denied ||
          req == LocationPermission.deniedForever) {
        return;
      }
    }

    _recording = true;
    _currentPoints.clear();
    _recordStart = DateTime.now();
    _sub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10, // PERFORMANCE: só emite a cada 10 m, evita flood de rebuilds
      ),
    ).listen(
      (pos) {
        _currentPoints.add(LatLng(pos.latitude, pos.longitude));
        notifyListeners();
      },
      // BUG: erro no stream (GPS desligado no meio) agora encerra sem travar.
      onError: (_) => stopRecording(),
      cancelOnError: false,
    );
    notifyListeners();
  }

  Future<void> stopRecording() async {
    if (!_recording) return;
    await _sub?.cancel();
    _sub = null;
    _recording = false;

    if (_currentPoints.length >= 2) {
      _tracks.add(Track(
        points: List.of(_currentPoints),
        start: _recordStart ?? DateTime.now(),
        end: DateTime.now(),
      ));
      await _storage.saveTracks(_tracks);
    }
    _currentPoints.clear();
    notifyListeners();
  }

  Future<void> removeTrack(int reversedIndex) async {
    final realIndex = _tracks.length - 1 - reversedIndex;
    if (realIndex >= 0 && realIndex < _tracks.length) {
      _tracks.removeAt(realIndex);
      await _storage.saveTracks(_tracks);
      notifyListeners();
    }
  }

  // ── Previsão por IA ────────────────────────────────────────────────────────
  bool get hasHistory => _checkIns.isNotEmpty || _tracks.isNotEmpty;

  Future<void> loadPrediction() async {
    if (!hasHistory) return;
    _loadingPrediction = true;
    notifyListeners();

    final summary = StringBuffer('Resumo do histórico do usuário:\n');
    summary.writeln('Check-ins:');
    for (final c in _checkIns.take(20)) {
      summary.writeln(
          '- ${c.name} às ${c.time.hour}h do dia ${c.time.day}/${c.time.month}');
    }
    summary.writeln('Trajetos registrados: ${_tracks.length}');
    summary.writeln(
        'Hora atual: ${DateTime.now().hour}h. Sugira melhores horários e lugares para hoje.');

    try {
      _prediction = await _ai.predictBestTimes(historySummary: summary.toString());
    } catch (_) {
      _prediction =
          'Com base nos seus check-ins, vale repetir os lugares que você mais visita nos horários habituais. (Sugestão da IA indisponível agora.)';
    }
    _loadingPrediction = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
