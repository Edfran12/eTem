import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/store_profile.dart';

class GeoCoordinates {
  const GeoCoordinates({required this.latitude, required this.longitude});

  final double latitude;
  final double longitude;
}

class CepLookupResult {
  const CepLookupResult({
    required this.cep,
    required this.city,
    required this.state,
    required this.neighborhood,
    required this.street,
    required this.coordinates,
    this.fromNetwork = true,
  });

  final String cep;
  final String city;
  final String state;
  final String neighborhood;
  final String street;
  final GeoCoordinates coordinates;
  final bool fromNetwork;
}

class UserLocationState {
  const UserLocationState({
    this.postalCode = '',
    this.city = 'Feira de Santana',
    this.state = 'BA',
    this.neighborhood = '',
    this.latitude = CepLocationService.defaultUserLatitude,
    this.longitude = CepLocationService.defaultUserLongitude,
    this.maxDistanceKm,
    this.allCities = false,
  });

  final String postalCode;
  final String city;
  final String state;
  final String neighborhood;
  final double latitude;
  final double longitude;
  final double? maxDistanceKm;
  final bool allCities;

  bool get hasCep => CepLocationService.normalizeCep(postalCode).length == 8;

  String get formattedCep => CepLocationService.formatCep(postalCode);

  GeoCoordinates get coordinates =>
      GeoCoordinates(latitude: latitude, longitude: longitude);

  String get topBarLabel {
    if (allCities) return 'Todas as cidades';
    final cityText = state.trim().isEmpty
        ? city.trim()
        : '${city.trim()} - ${state.trim()}';
    if (hasCep) {
      if (neighborhood.trim().isNotEmpty) {
        return '${neighborhood.trim()} • $formattedCep';
      }
      if (city.trim().isNotEmpty) {
        return '${city.trim()} • $formattedCep';
      }
      return 'CEP $formattedCep';
    }
    if (maxDistanceKm != null) {
      final radius = maxDistanceKm!.toStringAsFixed(0);
      if (city.trim().isEmpty) return 'Até $radius km';
      return '${city.trim()} • $radius km';
    }
    return cityText.isEmpty ? 'Feira de Santana - BA' : cityText;
  }

  UserLocationState copyWith({
    String? postalCode,
    String? city,
    String? state,
    String? neighborhood,
    double? latitude,
    double? longitude,
    double? maxDistanceKm,
    bool clearMaxDistance = false,
    bool? allCities,
  }) {
    return UserLocationState(
      postalCode: postalCode ?? this.postalCode,
      city: city ?? this.city,
      state: state ?? this.state,
      neighborhood: neighborhood ?? this.neighborhood,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      maxDistanceKm: clearMaxDistance
          ? null
          : (maxDistanceKm ?? this.maxDistanceKm),
      allCities: allCities ?? this.allCities,
    );
  }

  Map<String, dynamic> toJson() => {
    'postalCode': postalCode,
    'city': city,
    'state': state,
    'neighborhood': neighborhood,
    'latitude': latitude,
    'longitude': longitude,
    'maxDistanceKm': maxDistanceKm,
    'allCities': allCities,
  };

  factory UserLocationState.fromJson(Map<String, dynamic> json) {
    return UserLocationState(
      postalCode: (json['postalCode'] as String?) ?? '',
      city: (json['city'] as String?) ?? 'Feira de Santana',
      state: (json['state'] as String?) ?? 'BA',
      neighborhood: (json['neighborhood'] as String?) ?? '',
      latitude:
          (json['latitude'] as num?)?.toDouble() ??
          CepLocationService.defaultUserLatitude,
      longitude:
          (json['longitude'] as num?)?.toDouble() ??
          CepLocationService.defaultUserLongitude,
      maxDistanceKm: (json['maxDistanceKm'] as num?)?.toDouble(),
      allCities: (json['allCities'] as bool?) ?? false,
    );
  }
}

class UserLocationStore {
  UserLocationStore._();

  static const String _prefsKey = 'etem_user_location_v1';

  static final ValueNotifier<UserLocationState> locationNotifier =
      ValueNotifier<UserLocationState>(const UserLocationState());

  /// Incrementado sempre que coordenadas de lojas em segundo plano são resolvidas.
  static final ValueNotifier<int> storeCoordsRevision = ValueNotifier<int>(0);

  static bool _initialized = false;

  static Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        locationNotifier.value = UserLocationState.fromJson(decoded);
      }
    } catch (_) {
      // Ignora em ambientes de teste sem plugin persistente.
    }
  }

  static Future<void> update(UserLocationState next) async {
    locationNotifier.value = next;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, jsonEncode(next.toJson()));
    } catch (_) {
      // Ignora falha de cache local.
    }
  }

  static Future<void> resetToDefault() => update(const UserLocationState());
}

class CepLocationService {
  CepLocationService._();

  static const double defaultUserLatitude = -12.2745;
  static const double defaultUserLongitude = -38.9678;

  static final Map<String, CepLookupResult> _cepCache = {};
  static final Map<String, GeoCoordinates> _addressCache = {};
  static final Set<String> _pendingLookupKeys = {};

  static String normalizeCep(String raw) =>
      raw.replaceAll(RegExp(r'\D'), '');

  static String formatCep(String raw) {
    final digits = normalizeCep(raw);
    if (digits.length != 8) return raw.trim();
    return '${digits.substring(0, 5)}-${digits.substring(5)}';
  }

  static String _normalizeKey(String text) {
    const accents = 'áàâãäéèêëíìîïóòôõöúùûüçñ';
    const plain = 'aaaaaeeeeiiiiooooouuuucn';
    var normalized = text.trim().toLowerCase();
    for (var i = 0; i < accents.length; i++) {
      normalized = normalized.replaceAll(accents[i], plain[i]);
    }
    return normalized.replaceAll(RegExp(r'\s+'), ' ');
  }

  /// Fórmula de Haversine para distância geodésica em quilômetros.
  static double haversineKm(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const earthRadiusKm = 6371.0;
    final dLat = _degToRad(lat2 - lat1);
    final dLon = _degToRad(lon2 - lon1);
    final a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_degToRad(lat1)) *
            math.cos(_degToRad(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusKm * c;
  }

  static double _degToRad(double deg) => deg * (math.pi / 180.0);

  /// Coordenadas reais aproximadas por bairro de Feira de Santana - BA.
  static const Map<String, GeoCoordinates> _feiraNeighborhoodCoords = {
    'centro': GeoCoordinates(latitude: -12.2664, longitude: -38.9663),
    'kalilandia': GeoCoordinates(latitude: -12.2598, longitude: -38.9600),
    'capuchinhos': GeoCoordinates(latitude: -12.2585, longitude: -38.9570),
    'santa monica': GeoCoordinates(latitude: -12.2518, longitude: -38.9438),
    'brasilia': GeoCoordinates(latitude: -12.2555, longitude: -38.9475),
    'muchila': GeoCoordinates(latitude: -12.2758, longitude: -38.9510),
    'ponto central': GeoCoordinates(latitude: -12.2512, longitude: -38.9530),
    'queimadinha': GeoCoordinates(latitude: -12.2550, longitude: -38.9690),
    'caseb': GeoCoordinates(latitude: -12.2448, longitude: -38.9522),
    'cidade nova': GeoCoordinates(latitude: -12.2385, longitude: -38.9615),
    'sim': GeoCoordinates(latitude: -12.2450, longitude: -38.9210),
    'lagoa salgada': GeoCoordinates(latitude: -12.2380, longitude: -38.9320),
    'tomba': GeoCoordinates(latitude: -12.2930, longitude: -38.9560),
    'feira vii': GeoCoordinates(latitude: -12.2990, longitude: -38.9510),
    'parque ipe': GeoCoordinates(latitude: -12.2315, longitude: -38.9550),
    'sao joao': GeoCoordinates(latitude: -12.2485, longitude: -38.9655),
    'sobradinho': GeoCoordinates(latitude: -12.2480, longitude: -38.9830),
    'campo limpo': GeoCoordinates(latitude: -12.2380, longitude: -38.9820),
    'papagaio': GeoCoordinates(latitude: -12.2150, longitude: -38.9400),
    'mangabeira': GeoCoordinates(latitude: -12.2260, longitude: -38.9370),
    'conceicao': GeoCoordinates(latitude: -12.2340, longitude: -38.9300),
    'santo antonio dos prazeres': GeoCoordinates(
      latitude: -12.2580,
      longitude: -38.9180,
    ),
    'feira x': GeoCoordinates(latitude: -12.2810, longitude: -38.9380),
    'baraunas': GeoCoordinates(latitude: -12.2560, longitude: -38.9840),
    'rua nova': GeoCoordinates(latitude: -12.2440, longitude: -38.9790),
    'jardim cruzeiro': GeoCoordinates(latitude: -12.2390, longitude: -38.9750),
    'gabriela': GeoCoordinates(latitude: -12.2260, longitude: -38.9690),
    'subae': GeoCoordinates(latitude: -12.2750, longitude: -38.9350),
    'cis': GeoCoordinates(latitude: -12.3100, longitude: -38.9750),
    'pedra do descanso': GeoCoordinates(
      latitude: -12.2780,
      longitude: -38.9870,
    ),
    'novo horizonte': GeoCoordinates(latitude: -12.2220, longitude: -38.9850),
    'calumbi': GeoCoordinates(latitude: -12.2565, longitude: -38.9920),
    'conjunto feira ix': GeoCoordinates(
      latitude: -12.2547712,
      longitude: -38.9873571,
    ),
    'feira ix': GeoCoordinates(latitude: -12.2547712, longitude: -38.9873571),
  };

  /// Prefixos de CEP conhecidos de Feira de Santana - BA (fallback offline/rápido).
  static const Map<String, ({String neighborhood, GeoCoordinates coords})>
  _feiraCepPrefixFallback = {
    '44001': (
      neighborhood: 'Centro',
      coords: GeoCoordinates(latitude: -12.2664, longitude: -38.9663),
    ),
    '44002': (
      neighborhood: 'Centro',
      coords: GeoCoordinates(latitude: -12.2648, longitude: -38.9630),
    ),
    '44003': (
      neighborhood: 'Kalilândia',
      coords: GeoCoordinates(latitude: -12.2598, longitude: -38.9600),
    ),
    '44005': (
      neighborhood: 'Muchila',
      coords: GeoCoordinates(latitude: -12.2758, longitude: -38.9510),
    ),
    '44017': (
      neighborhood: 'Conjunto Feira IX',
      coords: GeoCoordinates(latitude: -12.2547712, longitude: -38.9873571),
    ),
    '44020': (
      neighborhood: 'Baraúnas',
      coords: GeoCoordinates(latitude: -12.2560, longitude: -38.9840),
    ),
    '44021': (
      neighborhood: 'Sobradinho',
      coords: GeoCoordinates(latitude: -12.2480, longitude: -38.9830),
    ),
    '44023': (
      neighborhood: 'Rua Nova',
      coords: GeoCoordinates(latitude: -12.2440, longitude: -38.9790),
    ),
    '44024': (
      neighborhood: 'Jardim Cruzeiro',
      coords: GeoCoordinates(latitude: -12.2390, longitude: -38.9750),
    ),
    '44032': (
      neighborhood: 'Campo Limpo',
      coords: GeoCoordinates(latitude: -12.2380, longitude: -38.9820),
    ),
    '44033': (
      neighborhood: 'Campo Limpo',
      coords: GeoCoordinates(latitude: -12.2184, longitude: -38.9712),
    ),
    '44050': (
      neighborhood: 'Queimadinha',
      coords: GeoCoordinates(latitude: -12.2550, longitude: -38.9690),
    ),
    '44051': (
      neighborhood: 'São João',
      coords: GeoCoordinates(latitude: -12.2485, longitude: -38.9655),
    ),
    '44052': (
      neighborhood: 'Caseb',
      coords: GeoCoordinates(latitude: -12.2448, longitude: -38.9522),
    ),
    '44053': (
      neighborhood: 'Cidade Nova',
      coords: GeoCoordinates(latitude: -12.2385, longitude: -38.9615),
    ),
    '44054': (
      neighborhood: 'Parque Ipê',
      coords: GeoCoordinates(latitude: -12.2315, longitude: -38.9550),
    ),
    '44056': (
      neighborhood: 'Mangabeira',
      coords: GeoCoordinates(latitude: -12.2260, longitude: -38.9370),
    ),
    '44059': (
      neighborhood: 'Papagaio',
      coords: GeoCoordinates(latitude: -12.2150, longitude: -38.9400),
    ),
    '44065': (
      neighborhood: 'Conceição',
      coords: GeoCoordinates(latitude: -12.2340, longitude: -38.9300),
    ),
    '44071': (
      neighborhood: 'Santo Antônio dos Prazeres',
      coords: GeoCoordinates(latitude: -12.2580, longitude: -38.9180),
    ),
    '44075': (
      neighborhood: 'Ponto Central',
      coords: GeoCoordinates(latitude: -12.2512, longitude: -38.9530),
    ),
    '44076': (
      neighborhood: 'Capuchinhos',
      coords: GeoCoordinates(latitude: -12.2585, longitude: -38.9570),
    ),
    '44077': (
      neighborhood: 'Santa Mônica',
      coords: GeoCoordinates(latitude: -12.2518, longitude: -38.9438),
    ),
    '44085': (
      neighborhood: 'SIM',
      coords: GeoCoordinates(latitude: -12.2450, longitude: -38.9210),
    ),
    '44088': (
      neighborhood: 'Brasília',
      coords: GeoCoordinates(latitude: -12.2555, longitude: -38.9475),
    ),
    '44090': (
      neighborhood: 'Tomba',
      coords: GeoCoordinates(latitude: -12.2930, longitude: -38.9560),
    ),
    '44091': (
      neighborhood: 'Tomba',
      coords: GeoCoordinates(latitude: -12.2950, longitude: -38.9530),
    ),
  };

  /// Cidades principais de fallback caso uma consulta externa falhe sem rede.
  static const Map<String, GeoCoordinates> _cityCenterCoords = {
    'feira de santana': GeoCoordinates(
      latitude: -12.2669,
      longitude: -38.9669,
    ),
    'salvador': GeoCoordinates(latitude: -12.9714, longitude: -38.5014),
    'lauro de freitas': GeoCoordinates(
      latitude: -12.8978,
      longitude: -38.3275,
    ),
    'camacari': GeoCoordinates(latitude: -12.6997, longitude: -38.3264),
    'sao goncalo dos campos': GeoCoordinates(
      latitude: -12.4316,
      longitude: -38.9664,
    ),
    'conceicao da feira': GeoCoordinates(
      latitude: -12.5050,
      longitude: -38.9990,
    ),
    'santo estevao': GeoCoordinates(latitude: -12.4330, longitude: -39.2510),
    'alagoinhas': GeoCoordinates(latitude: -12.1356, longitude: -38.4192),
    'vitoria da conquista': GeoCoordinates(
      latitude: -14.8661,
      longitude: -40.8394,
    ),
    'ilheus': GeoCoordinates(latitude: -14.7936, longitude: -39.0464),
    'itabuna': GeoCoordinates(latitude: -14.7876, longitude: -39.2781),
    'sao paulo': GeoCoordinates(latitude: -23.5505, longitude: -46.6333),
    'rio de janeiro': GeoCoordinates(latitude: -22.9068, longitude: -43.1729),
    'belo horizonte': GeoCoordinates(latitude: -19.9167, longitude: -43.9345),
    'brasilia': GeoCoordinates(latitude: -15.7942, longitude: -47.8822),
  };

  /// Consulta o CEP nas APIs públicas brasileiras (BrasilAPI v2, AwesomeAPI, ViaCEP)
  /// com resolução automática de coordenadas geográficas (latitude/longitude).
  static Future<CepLookupResult?> lookupCep(
    String rawCep, {
    http.Client? client,
  }) async {
    final digits = normalizeCep(rawCep);
    if (digits.length != 8) return null;

    final cached = _cepCache[digits];
    if (cached != null) return cached;

    final ownsClient = client == null;
    final httpClient = client ?? http.Client();

    try {
      String city = '';
      String state = '';
      String neighborhood = '';
      String street = '';
      double? lat;
      double? lng;

      // 1. BrasilAPI v2 (retorna endereço + coordenadas geográficas quando disponíveis)
      try {
        final response = await httpClient
            .get(Uri.parse('https://brasilapi.com.br/api/cep/v2/$digits'))
            .timeout(const Duration(seconds: 5));
        if (response.statusCode == 200) {
          final json = jsonDecode(response.body) as Map<String, dynamic>;
          city = (json['city'] as String?) ?? '';
          state = (json['state'] as String?) ?? '';
          neighborhood = (json['neighborhood'] as String?) ?? '';
          street = (json['street'] as String?) ?? '';
          final location = json['location'];
          if (location is Map<String, dynamic>) {
            final coords = location['coordinates'];
            if (coords is Map<String, dynamic>) {
              lat = _parseCoord(coords['latitude']);
              lng = _parseCoord(coords['longitude']);
            }
          }
        }
      } catch (_) {}

      // 2. AwesomeAPI CEP (ótimo fallback com latitude/longitude em quase todo Brasil)
      if (lat == null || lng == null || city.isEmpty) {
        try {
          final response = await httpClient
              .get(Uri.parse('https://cep.awesomeapi.com.br/json/$digits'))
              .timeout(const Duration(seconds: 5));
          if (response.statusCode == 200) {
            final json = jsonDecode(response.body) as Map<String, dynamic>;
            if (city.isEmpty) city = (json['city'] as String?) ?? '';
            if (state.isEmpty) state = (json['state'] as String?) ?? '';
            if (neighborhood.isEmpty) {
              neighborhood = (json['district'] as String?) ?? '';
            }
            if (street.isEmpty) street = (json['address'] as String?) ?? '';
            lat ??= _parseCoord(json['lat']);
            lng ??= _parseCoord(json['lng']);
          }
        } catch (_) {}
      }

      // 3. ViaCEP como reforço de endereço caso os anteriores tenham falhado
      if (city.isEmpty) {
        try {
          final response = await httpClient
              .get(Uri.parse('https://viacep.com.br/ws/$digits/json/'))
              .timeout(const Duration(seconds: 5));
          if (response.statusCode == 200) {
            final json = jsonDecode(response.body) as Map<String, dynamic>;
            if (json['erro'] != true) {
              city = (json['localidade'] as String?) ?? '';
              state = (json['uf'] as String?) ?? '';
              neighborhood = (json['bairro'] as String?) ?? '';
              street = (json['logradouro'] as String?) ?? '';
            }
          }
        } catch (_) {}
      }

      // 4. Se obteve cidade/bairro mas ainda sem lat/lng, consulta Nominatim ou tabela local
      if ((lat == null || lng == null) && city.isNotEmpty) {
        final localCoords = _resolveLocalNeighborhoodOrCity(
          neighborhood: neighborhood,
          city: city,
          cepDigits: digits,
        );
        if (localCoords != null) {
          lat = localCoords.latitude;
          lng = localCoords.longitude;
        } else {
          final nominatim = await geocodeAddress(
            street: street,
            neighborhood: neighborhood,
            city: city,
            state: state,
            client: httpClient,
          );
          if (nominatim != null) {
            lat = nominatim.latitude;
            lng = nominatim.longitude;
          }
        }
      }

      // 5. Se a rede estiver totalmente indisponível mas o CEP for da faixa local
      if (city.isEmpty) {
        final localFallback = _localFallbackForCep(digits);
        if (localFallback != null) {
          _cepCache[digits] = localFallback;
          return localFallback;
        }
        return null;
      }

      final resolvedCoords =
          (lat != null && lng != null)
              ? GeoCoordinates(latitude: lat, longitude: lng)
              : (_resolveLocalNeighborhoodOrCity(
                      neighborhood: neighborhood,
                      city: city,
                      cepDigits: digits,
                    ) ??
                    const GeoCoordinates(
                      latitude: defaultUserLatitude,
                      longitude: defaultUserLongitude,
                    ));

      final result = CepLookupResult(
        cep: formatCep(digits),
        city: city.trim(),
        state: state.trim(),
        neighborhood: neighborhood.trim(),
        street: street.trim(),
        coordinates: resolvedCoords,
      );
      _cepCache[digits] = result;
      return result;
    } finally {
      if (ownsClient) httpClient.close();
    }
  }

  /// Geocodifica um endereço (rua/bairro/cidade) via tabela local + Nominatim.
  static Future<GeoCoordinates?> geocodeAddress({
    String street = '',
    String neighborhood = '',
    String city = '',
    String state = '',
    http.Client? client,
  }) async {
    final key = _normalizeKey('$street|$neighborhood|$city|$state');
    if (key.replaceAll('|', '').isEmpty) return null;

    final cached = _addressCache[key];
    if (cached != null) return cached;

    final local = _resolveLocalNeighborhoodOrCity(
      neighborhood: neighborhood,
      city: city,
    );
    if (local != null && street.trim().isEmpty) {
      _addressCache[key] = local;
      return local;
    }

    final ownsClient = client == null;
    final httpClient = client ?? http.Client();
    try {
      final queryParts = [
        if (street.trim().isNotEmpty) street.trim(),
        if (neighborhood.trim().isNotEmpty) neighborhood.trim(),
        if (city.trim().isNotEmpty) city.trim(),
        if (state.trim().isNotEmpty) state.trim(),
        'Brasil',
      ].join(', ');
      final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
        'q': queryParts,
        'format': 'json',
        'limit': '1',
        'countrycodes': 'br',
      });
      final response = await httpClient
          .get(uri, headers: const {'User-Agent': 'eTemMarketplace/1.0'})
          .timeout(const Duration(seconds: 5));
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is List && decoded.isNotEmpty) {
          final first = decoded.first as Map<String, dynamic>;
          final lat = _parseCoord(first['lat']);
          final lng = _parseCoord(first['lon']);
          if (lat != null && lng != null) {
            final coords = GeoCoordinates(latitude: lat, longitude: lng);
            _addressCache[key] = coords;
            return coords;
          }
        }
      }
    } catch (_) {} finally {
      if (ownsClient) httpClient.close();
    }

    if (local != null) {
      _addressCache[key] = local;
      return local;
    }
    return null;
  }

  /// Resolve coordenadas de forma síncrona usando dados salvos, cache ou bairros conhecidos.
  static GeoCoordinates? resolveCoordinatesSync({
    double? latitude,
    double? longitude,
    String postalCode = '',
    String neighborhood = '',
    String city = '',
    String address = '',
  }) {
    if (latitude != null &&
        longitude != null &&
        (latitude != 0.0 || longitude != 0.0)) {
      return GeoCoordinates(latitude: latitude, longitude: longitude);
    }

    final digits = normalizeCep(postalCode);
    if (digits.length == 8 && _cepCache.containsKey(digits)) {
      return _cepCache[digits]!.coordinates;
    }

    final addrKey = _normalizeKey('$address|$neighborhood|$city|');
    if (_addressCache.containsKey(addrKey)) {
      return _addressCache[addrKey];
    }

    return _resolveLocalNeighborhoodOrCity(
      neighborhood: neighborhood,
      city: city,
      cepDigits: digits,
    );
  }

  /// Calcula a distância (em km) do ponto do usuário até a loja.
  static double? distanceToStore(
    StoreProfile store,
    UserLocationState userLocation,
  ) {
    final storeCoords = resolveCoordinatesSync(
      latitude: store.latitude,
      longitude: store.longitude,
      postalCode: store.postalCode,
      neighborhood: store.neighborhood,
      city: store.city,
      address: store.address,
    );

    if (storeCoords != null) {
      return haversineKm(
        userLocation.latitude,
        userLocation.longitude,
        storeCoords.latitude,
        storeCoords.longitude,
      );
    }

    if (store.hasDistance && !userLocation.hasCep) {
      return store.distanceInKm;
    }

    return null;
  }

  /// Resolve em segundo plano coordenadas de lojas que ainda não possuem lat/lng salvos.
  static void ensureStoresGeocoded(Iterable<StoreProfile> stores) {
    for (final store in stores) {
      if (store.latitude != null && store.longitude != null) continue;
      final cepDigits = normalizeCep(store.postalCode);
      final cacheId =
          cepDigits.length == 8
              ? 'cep:$cepDigits'
              : 'addr:${_normalizeKey('${store.address}|${store.neighborhood}|${store.city}')}';
      if (_pendingLookupKeys.contains(cacheId)) continue;
      if (resolveCoordinatesSync(
            postalCode: store.postalCode,
            neighborhood: store.neighborhood,
            city: store.city,
            address: store.address,
          ) !=
          null &&
          cepDigits.length != 8) {
        continue;
      }
      _pendingLookupKeys.add(cacheId);
      unawaited(_resolveStoreInBackground(store));
    }
  }

  static Future<void> _resolveStoreInBackground(StoreProfile store) async {
    var updated = false;
    final digits = normalizeCep(store.postalCode);
    if (digits.length == 8 && !_cepCache.containsKey(digits)) {
      final result = await lookupCep(digits);
      if (result != null) updated = true;
    } else if (store.city.trim().isNotEmpty) {
      final coords = await geocodeAddress(
        street: store.address,
        neighborhood: store.neighborhood,
        city: store.city,
      );
      if (coords != null) updated = true;
    }
    if (updated) {
      UserLocationStore.storeCoordsRevision.value++;
    }
  }

  static GeoCoordinates? _resolveLocalNeighborhoodOrCity({
    required String neighborhood,
    required String city,
    String cepDigits = '',
  }) {
    if (cepDigits.length >= 5) {
      final prefix = cepDigits.substring(0, 5);
      final match = _feiraCepPrefixFallback[prefix];
      if (match != null) return match.coords;
    }

    final normCity = _normalizeKey(city);
    final normNeighborhood = _normalizeKey(neighborhood);

    if (normCity.isEmpty || normCity.contains('feira de santana')) {
      final bairroCoords = _feiraNeighborhoodCoords[normNeighborhood];
      if (bairroCoords != null) return bairroCoords;

      for (final entry in _feiraNeighborhoodCoords.entries) {
        if (normNeighborhood.isNotEmpty &&
            (normNeighborhood.contains(entry.key) ||
                entry.key.contains(normNeighborhood))) {
          return entry.value;
        }
      }
    }

    if (normCity.isNotEmpty) {
      for (final entry in _cityCenterCoords.entries) {
        if (normCity.contains(entry.key) || entry.key.contains(normCity)) {
          return entry.value;
        }
      }
    }

    // Qualquer CEP 440xx-xxx que não bateu na faixa exata é de Feira de Santana
    if (cepDigits.startsWith('440') || cepDigits.startsWith('441')) {
      return const GeoCoordinates(latitude: -12.2669, longitude: -38.9669);
    }

    return null;
  }

  static CepLookupResult? _localFallbackForCep(String digits) {
    if (digits.length != 8) return null;
    final prefix = digits.substring(0, 5);
    final feiraMatch = _feiraCepPrefixFallback[prefix];
    if (feiraMatch != null) {
      return CepLookupResult(
        cep: formatCep(digits),
        city: 'Feira de Santana',
        state: 'BA',
        neighborhood: feiraMatch.neighborhood,
        street: '',
        coordinates: feiraMatch.coords,
        fromNetwork: false,
      );
    }
    if (digits.startsWith('440') || digits.startsWith('441')) {
      return CepLookupResult(
        cep: formatCep(digits),
        city: 'Feira de Santana',
        state: 'BA',
        neighborhood: 'Centro',
        street: '',
        coordinates: const GeoCoordinates(
          latitude: -12.2669,
          longitude: -38.9669,
        ),
        fromNetwork: false,
      );
    }
    return null;
  }

  static double? _parseCoord(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    if (value is String) {
      final parsed = double.tryParse(value.trim().replaceAll(',', '.'));
      return parsed;
    }
    return null;
  }
}
