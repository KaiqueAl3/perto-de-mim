class CheckIn {
  final String name;
  final double latitude;
  final double longitude;
  final DateTime time;
  final String? note;

  CheckIn({
    required this.name,
    required this.latitude,
    required this.longitude,
    DateTime? time,
    this.note,
  }) : time = time ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'name': name,
        'lat': latitude,
        'lon': longitude,
        'time': time.toIso8601String(),
        'note': note,
      };

  factory CheckIn.fromJson(Map<String, dynamic> j) => CheckIn(
        name: j['name'] as String? ?? 'Local',
        latitude: (j['lat'] as num?)?.toDouble() ?? 0,
        longitude: (j['lon'] as num?)?.toDouble() ?? 0,
        time: DateTime.tryParse(j['time'] as String? ?? '') ?? DateTime.now(),
        note: j['note'] as String?,
      );
}
