import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

import '../utils/app_exception.dart';

/// Obtém a posição atual do telemóvel através do GPS e o nome do sítio
/// onde a pessoa está.
class LocationService {
  LocationService({http.Client? client}) : _client = client ?? http.Client();

  static const String _title = 'Localização indisponível';

  final http.Client _client;

  /// Nomes já encontrados, para não perguntar duas vezes pelo mesmo sítio.
  final Map<String, String> _placeNames = {};

  Future<Position> currentPosition() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const AppException(
          'Liga a localização do telemóvel e tenta outra vez.',
          title: _title);
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw const AppException(
          'Sem autorização, o MyDay não consegue saber onde estás.',
          title: _title);
    }
    if (permission == LocationPermission.deniedForever) {
      throw const AppException(
        'A localização foi bloqueada para o MyDay. Podes autorizá-la nas definições do telemóvel.',
        title: _title,
      );
    }

    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
    } on Exception {
      throw const AppException(
          'Não foi possível obter a posição. Tenta num sítio com melhor sinal.',
          title: _title);
    }
  }

  /// Nome do sítio (por exemplo "IADE, Lisboa") a partir das coordenadas.
  /// Usa o serviço gratuito do OpenStreetMap (Nominatim), o mesmo do mapa.
  /// Devolve null se não houver internet ou se o sítio não tiver nome.
  Future<String?> placeName(double latitude, double longitude) async {
    final key =
        '${latitude.toStringAsFixed(4)},${longitude.toStringAsFixed(4)}';
    final saved = _placeNames[key];
    if (saved != null) return saved;

    final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
      'format': 'jsonv2',
      'lat': '$latitude',
      'lon': '$longitude',
      'zoom': '18',
      'accept-language': 'pt',
    });
    try {
      // O OpenStreetMap pede que cada app se identifique. No browser não se
      // pode mudar o User-Agent, por isso só se envia no telemóvel.
      final headers =
          kIsWeb ? <String, String>{} : {'User-Agent': 'MyDay-IADE-G05'};
      final response = await _client
          .get(uri, headers: headers)
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return null;

      final data =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      final address = data['address'] as Map<String, dynamic>? ?? {};
      final name = data['name'] as String? ?? '';
      final place = name.isNotEmpty ? name : address['road'] as String?;
      final city = (address['city'] ??
          address['town'] ??
          address['village'] ??
          address['municipality']) as String?;

      final parts = <String>{
        if (place != null && place.isNotEmpty) place,
        if (city != null && city.isNotEmpty) city,
      };
      if (parts.isEmpty) return null;

      var placeName = parts.join(', ');
      // nta_local tem no máximo 150 caracteres.
      if (placeName.length > 150) placeName = placeName.substring(0, 150);
      _placeNames[key] = placeName;
      return placeName;
    } catch (_) {
      return null;
    }
  }
}
