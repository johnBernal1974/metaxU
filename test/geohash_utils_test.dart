import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:apptaxis/utils/geohash_utils.dart';

const double latitud = 4.1350717;
const double longitud = -73.6271583;
const double radioTierra = 6371000.0;

/// Calcula una coordenada a determinada distancia
/// y dirección desde el punto de origen.
List<double> puntoDestino(
  double lat,
  double lng,
  double distancia,
  double direccion,
) {
  final latRad = lat * math.pi / 180;
  final lngRad = lng * math.pi / 180;
  final direccionRad = direccion * math.pi / 180;
  final distanciaAngular = distancia / radioTierra;

  final nuevaLat = math.asin(
    math.sin(latRad) * math.cos(distanciaAngular) +
        math.cos(latRad) * math.sin(distanciaAngular) * math.cos(direccionRad),
  );

  final nuevaLng = lngRad +
      math.atan2(
        math.sin(direccionRad) * math.sin(distanciaAngular) * math.cos(latRad),
        math.cos(distanciaAngular) - math.sin(latRad) * math.sin(nuevaLat),
      );

  final latGrados = nuevaLat * 180 / math.pi;
  final lngGrados = nuevaLng * 180 / math.pi;

  return [
    latGrados,
    ((lngGrados + 540) % 360) - 180,
  ];
}

void main() {
  group('Codificación geohash', () {
    test('Coincide con el geohash de Firebase', () {
      expect(
        GeohashUtils.encode(
          latitud,
          longitud,
          precision: 9,
        ),
        'd2exs8f2d',
      );
    });

    test('Genera un prefijo compatible de seis caracteres', () {
      expect(
        GeohashUtils.encode(latitud, longitud),
        'd2exs8',
      );
    });

    test('Coincide con una referencia geohash conocida', () {
      expect(
        GeohashUtils.encode(
          42.6,
          -5.6,
          precision: 5,
        ),
        'ezs42',
      );
    });

    test('Rechaza latitudes inválidas', () {
      expect(
        () => GeohashUtils.encode(91, longitud),
        throwsArgumentError,
      );
    });

    test('Rechaza longitudes inválidas', () {
      expect(
        () => GeohashUtils.encode(latitud, 181),
        throwsArgumentError,
      );
    });

    test('Rechaza coordenadas no finitas', () {
      expect(
        () => GeohashUtils.encode(double.nan, longitud),
        throwsArgumentError,
      );
    });

    test('Rechaza precisiones inválidas', () {
      expect(
        () => GeohashUtils.encode(
          latitud,
          longitud,
          precision: 0,
        ),
        throwsArgumentError,
      );
    });
  });

  group('Cobertura geográfica del radar', () {
    for (final radio in [700.0, 800.0, 900.0]) {
      test('Incluye el origen para radio de $radio metros', () {
        final sectores = GeohashUtils.prefixesForRadius(
          latitude: latitud,
          longitude: longitud,
          radiusMeters: radio,
        );

        expect(
          sectores.contains(
            GeohashUtils.encode(latitud, longitud),
          ),
          isTrue,
        );
      });

      test('Cobertura circular completa de $radio metros', () {
        final sectores = GeohashUtils.prefixesForRadius(
          latitude: latitud,
          longitude: longitud,
          radiusMeters: radio,
        );

        for (double distancia = 0; distancia <= radio; distancia += 50) {
          for (int direccion = 0; direccion < 360; direccion += 5) {
            final punto = puntoDestino(
              latitud,
              longitud,
              distancia,
              direccion.toDouble(),
            );

            final hash = GeohashUtils.encode(
              punto[0],
              punto[1],
            );

            expect(
              sectores.contains(hash),
              isTrue,
              reason: 'Taxi excluido: distancia=$distancia, '
                  'dirección=$direccion, hash=$hash',
            );
          }
        }
      });
    }

    test('La expansión conserva los sectores anteriores', () {
      final sectores700 = GeohashUtils.prefixesForRadius(
        latitude: latitud,
        longitude: longitud,
        radiusMeters: 700,
      );

      final sectores800 = GeohashUtils.prefixesForRadius(
        latitude: latitud,
        longitude: longitud,
        radiusMeters: 800,
      );

      final sectores900 = GeohashUtils.prefixesForRadius(
        latitude: latitud,
        longitude: longitud,
        radiusMeters: 900,
      );

      expect(sectores800.containsAll(sectores700), isTrue);
      expect(sectores900.containsAll(sectores800), isTrue);
    });

    test('Incluye puntos en límites de sectores geohash', () {
      final sectores = GeohashUtils.prefixesForRadius(
        latitude: 0,
        longitude: 0,
        radiusMeters: 900,
      );

      for (final lat in [-0.001, 0.001]) {
        for (final lng in [-0.001, 0.001]) {
          expect(
            sectores.contains(
              GeohashUtils.encode(lat, lng),
            ),
            isTrue,
          );
        }
      }
    });

    test('Cubre ambos lados del meridiano 180', () {
      final sectores = GeohashUtils.prefixesForRadius(
        latitude: 0,
        longitude: 179.999,
        radiusMeters: 900,
      );

      expect(
        sectores.contains(
          GeohashUtils.encode(0, -179.999),
        ),
        isTrue,
      );
    });

    test('Genera prefijos de seis caracteres', () {
      final sectores = GeohashUtils.prefixesForRadius(
        latitude: latitud,
        longitude: longitud,
        radiusMeters: 900,
      );

      expect(sectores, isNotEmpty);

      expect(
        sectores.every((hash) => hash.length == 6),
        isTrue,
      );
    });

    test('Rechaza radio cero', () {
      expect(
        () => GeohashUtils.prefixesForRadius(
          latitude: latitud,
          longitude: longitud,
          radiusMeters: 0,
        ),
        throwsArgumentError,
      );
    });

    test('Rechaza radio negativo', () {
      expect(
        () => GeohashUtils.prefixesForRadius(
          latitude: latitud,
          longitude: longitud,
          radiusMeters: -100,
        ),
        throwsArgumentError,
      );
    });

    test('Rechaza radio superior al límite permitido', () {
      expect(
        () => GeohashUtils.prefixesForRadius(
          latitude: latitud,
          longitude: longitud,
          radiusMeters: 10001,
        ),
        throwsArgumentError,
      );
    });
  });
}
