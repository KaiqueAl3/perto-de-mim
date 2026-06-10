import 'package:flutter/material.dart';

class Place {
  final String name;
  final String category;
  final double latitude;
  final double longitude;
  final double distanceMeters;
  final String? reason;

  const Place({
    required this.name,
    required this.category,
    required this.latitude,
    required this.longitude,
    required this.distanceMeters,
    this.reason,
  });

  bool get hasValidLocation =>
      !(latitude == 0.0 && longitude == 0.0) &&
      latitude.abs() <= 90 &&
      longitude.abs() <= 180;

  String get formattedDistance {
    if (distanceMeters < 1000) {
      return '${distanceMeters.round()} m';
    }
    return '${(distanceMeters / 1000).toStringAsFixed(1)} km';
  }

  IconData get icon => iconForCategory(category);

  Place withReason(String reason) => Place(
        name: name,
        category: category,
        latitude: latitude,
        longitude: longitude,
        distanceMeters: distanceMeters,
        reason: reason,
      );

  factory Place.fromAiJson(Map<String, dynamic> json) {
    return Place(
      name: json['nome'] as String? ?? 'Desconhecido',
      category: json['categoria'] as String? ?? '',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      distanceMeters: (json['distancia_metros'] as num?)?.toDouble() ?? 0.0,
      reason: json['motivo'] as String?,
    );
  }

  Map<String, dynamic> toSummaryMap() => {
        'nome': name,
        'tipo': category,
        'distancia_metros': distanceMeters.round(),
        'latitude': latitude,
        'longitude': longitude,
      };
}

/// Ícone padrão por categoria — usado em marcadores e cards.
IconData iconForCategory(String category) {
  switch (category) {
    case 'Restaurantes':
    case 'Comer':
      return Icons.restaurant;
    case 'Cafés':
    case 'Café':
      return Icons.local_cafe;
    case 'Farmácias':
    case 'Saúde/Farmácia':
      return Icons.local_pharmacy;
    case 'Compras':
      return Icons.shopping_bag;
    case 'Lazer':
    case 'Passear/Lazer':
      return Icons.park;
    case 'Pontos de interesse':
      return Icons.attractions;
    default:
      return Icons.place;
  }
}
