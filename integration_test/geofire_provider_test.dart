import 'package:flutter/foundation.dart';

import 'package:apptaxis/firebase_options.dart';
import 'package:apptaxis/providers/geofire_provider.dart';
import 'package:apptaxis/utils/geohash_utils.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:integration_test/integration_test.dart';

const double latitud = 4.1350717;
const double longitud = -73.6271583;

Set<String> conductoresDentroDelRadio(
  List<DocumentSnapshot> documentos,
  double radioMetros,
) {
  final resultado = <String>{};

  for (final documento in documentos) {
    final data = documento.data();

    if (data is! Map<String, dynamic>) {
      continue;
    }

    if (data['status'] != 'driver_available') {
      continue;
    }

    final position = data['position'];

    if (position is! Map) {
      continue;
    }

    final geopoint = position['geopoint'];

    if (geopoint is! GeoPoint) {
      continue;
    }

    final distancia = Geolocator.distanceBetween(
      latitud,
      longitud,
      geopoint.latitude,
      geopoint.longitude,
    );

    if (distancia.isFinite && distancia <= radioMetros) {
      resultado.add(documento.id);
    }
  }

  return resultado;
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    debugPrint('========================================');
    debugPrint('PROYECTO: ${Firebase.app().options.projectId}');
    debugPrint(
      'Usuario autenticado: '
      '${FirebaseAuth.instance.currentUser != null}',
    );
    debugPrint('========================================');

    expect(
      Firebase.app().options.projectId,
      'apptaxi-e641d',
    );
  });

  testWidgets(
    'Comparación del radar original y geográfico',
    (tester) async {
      final provider = GeofireProvider();

      const timeout = Duration(seconds: 30);

      for (final radio in [0.7, 0.8, 0.9]) {
        final radioMetros = radio * 1000;

        final cronometroOriginal = Stopwatch()..start();

        final originales = await provider
            .getNearbyDrivers(latitud, longitud, radio)
            .first
            .timeout(timeout);

        cronometroOriginal.stop();

        final cronometroNuevo = Stopwatch()..start();

        final nuevos = await provider
            .getNearbyDriversByGeohash(
              latitud,
              longitud,
              radio,
            )
            .first
            .timeout(timeout);

        cronometroNuevo.stop();

        final idsOriginales = conductoresDentroDelRadio(
          originales,
          radioMetros,
        );

        final idsNuevos = nuevos.map((doc) => doc.id).toSet();

        final faltantes = idsOriginales.difference(idsNuevos);

        final adicionales = idsNuevos.difference(idsOriginales);

        final sectores = GeohashUtils.prefixesForRadius(
          latitude: latitud,
          longitude: longitud,
          radiusMeters: radioMetros * 1.01,
        );

        debugPrint('========================================');
        debugPrint('RADIO: $radioMetros metros');
        debugPrint('Sectores consultados: ${sectores.length}');
        debugPrint('Documentos sistema original: ${originales.length}');
        debugPrint('Conductores cercanos original: ${idsOriginales.length}');
        debugPrint('Conductores cercanos nuevo: ${idsNuevos.length}');
        debugPrint('Conductores faltantes: ${faltantes.length}');
        debugPrint('Conductores adicionales: ${adicionales.length}');
        debugPrint(
            'Tiempo original: ${cronometroOriginal.elapsedMilliseconds} ms');
        debugPrint('Tiempo nuevo: ${cronometroNuevo.elapsedMilliseconds} ms');
        debugPrint('========================================');

        expect(
          nuevos.length,
          idsNuevos.length,
          reason: 'El nuevo radar contiene duplicados',
        );

        expect(
          idsNuevos,
          conductoresDentroDelRadio(nuevos, radioMetros),
          reason: 'El nuevo radar devuelve taxis fuera del radio',
        );

        // Los conductores pueden moverse entre ambas consultas.
        // Las diferencias se registran para su revisión.
      }
    },
  );
}
