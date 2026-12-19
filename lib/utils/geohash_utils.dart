import 'dart:math' as math;

/// Utilidades geográficas para las consultas de conductores cercanos.
///
/// No depende de Firebase ni de paquetes externos.
class GeohashUtils {
  GeohashUtils._();

  static const String _base32 = '0123456789bcdefghjkmnpqrstuvwxyz';

  static const double _earthRadiusMeters = 6371000.0;

  /// Codifica una coordenada utilizando el estándar geohash.
  static String encode(
    double latitude,
    double longitude, {
    int precision = 6,
  }) {
    if (!latitude.isFinite || latitude < -90 || latitude > 90) {
      throw ArgumentError('Latitud inválida');
    }

    if (!longitude.isFinite || longitude < -180 || longitude > 180) {
      throw ArgumentError('Longitud inválida');
    }

    if (precision < 1 || precision > 12) {
      throw ArgumentError('Precisión geohash inválida');
    }

    double latMin = -90;
    double latMax = 90;
    double lonMin = -180;
    double lonMax = 180;

    bool evenBit = true;
    int bit = 0;
    int character = 0;

    final result = StringBuffer();

    while (result.length < precision) {
      if (evenBit) {
        final mid = (lonMin + lonMax) / 2;

        if (longitude >= mid) {
          character = (character << 1) | 1;
          lonMin = mid;
        } else {
          character <<= 1;
          lonMax = mid;
        }
      } else {
        final mid = (latMin + latMax) / 2;

        if (latitude >= mid) {
          character = (character << 1) | 1;
          latMin = mid;
        } else {
          character <<= 1;
          latMax = mid;
        }
      }

      evenBit = !evenBit;
      bit++;

      if (bit == 5) {
        result.write(_base32[character]);
        bit = 0;
        character = 0;
      }
    }

    return result.toString();
  }

  /// Devuelve los prefijos geohash que cubren completamente
  /// el rectángulo envolvente del radio solicitado.
  ///
  /// El proveedor deberá aplicar posteriormente un filtro
  /// de distancia real para descartar resultados externos
  /// al círculo de búsqueda.
  static Set<String> prefixesForRadius({
    required double latitude,
    required double longitude,
    required double radiusMeters,
    int precision = 6,
  }) {
    if (!latitude.isFinite ||
        latitude < -90 ||
        latitude > 90 ||
        !longitude.isFinite ||
        longitude < -180 ||
        longitude > 180) {
      throw ArgumentError('Coordenadas inválidas');
    }

    if (!radiusMeters.isFinite || radiusMeters <= 0 || radiusMeters > 10000) {
      throw ArgumentError('Radio de búsqueda inválido');
    }

    if (precision < 1 || precision > 6) {
      throw ArgumentError('Precisión de búsqueda inválida');
    }

    const degreesToRadians = math.pi / 180;
    const radiansToDegrees = 180 / math.pi;

    final latitudeRadians = latitude * degreesToRadians;
    final angularRadius = radiusMeters / _earthRadiusMeters;

    final latitudeDelta = angularRadius * radiansToDegrees;

    final minLatitude = math.max(-90.0, latitude - latitudeDelta);

    final maxLatitude = math.min(90.0, latitude + latitudeDelta);

    double longitudeDelta;

    if (minLatitude <= -90 || maxLatitude >= 90) {
      longitudeDelta = 180;
    } else {
      final ratio = math.sin(angularRadius) / math.cos(latitudeRadians);

      longitudeDelta = math.asin(ratio.clamp(-1.0, 1.0)) * radiansToDegrees;
    }

    final totalBits = precision * 5;
    final longitudeBits = (totalBits + 1) ~/ 2;
    final latitudeBits = totalBits ~/ 2;

    final longitudeCells = 1 << longitudeBits;
    final latitudeCells = 1 << latitudeBits;

    final longitudeStep = 360.0 / longitudeCells;
    final latitudeStep = 180.0 / latitudeCells;

    final minLatIndex = ((minLatitude + 90) / latitudeStep)
        .floor()
        .clamp(0, latitudeCells - 1)
        .toInt();

    final maxLatIndex = ((maxLatitude + 90) / latitudeStep)
        .floor()
        .clamp(0, latitudeCells - 1)
        .toInt();

    final minLonIndex =
        ((longitude - longitudeDelta + 180) / longitudeStep).floor();

    final maxLonIndex =
        ((longitude + longitudeDelta + 180) / longitudeStep).floor();

    final prefixes = <String>{};

    for (int latIndex = minLatIndex; latIndex <= maxLatIndex; latIndex++) {
      final cellLatitude = -90 + (latIndex + 0.5) * latitudeStep;

      for (int lonIndex = minLonIndex; lonIndex <= maxLonIndex; lonIndex++) {
        final wrappedLonIndex =
            ((lonIndex % longitudeCells) + longitudeCells) % longitudeCells;

        final cellLongitude = -180 + (wrappedLonIndex + 0.5) * longitudeStep;

        prefixes.add(
          encode(
            cellLatitude,
            cellLongitude,
            precision: precision,
          ),
        );
      }
    }

    return prefixes;
  }
}
