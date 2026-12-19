import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';

import '../utils/geohash_utils.dart';

class GeofireProvider {
  final CollectionReference _ref =
      FirebaseFirestore.instance.collection('Locations');

  // Método original.
  // Se conserva para los flujos existentes.
  Stream<List<DocumentSnapshot>> getNearbyDrivers(
    double lat,
    double lng,
    double radius,
  ) {
    return _ref
        .where('status', isEqualTo: 'driver_available')
        .snapshots()
        .map((snapshot) => snapshot.docs);
  }

  // Nuevo radar geográfico.
  // El radio recibido se expresa en kilómetros.
  Stream<List<DocumentSnapshot>> getNearbyDriversByGeohash(
    double lat,
    double lng,
    double radius,
  ) {
    final radiusMeters = radius * 1000;

    // Margen conservador para las diferencias entre
    // el cálculo esférico y la distancia geodésica.
    final prefixes = GeohashUtils.prefixesForRadius(
      latitude: lat,
      longitude: lng,
      radiusMeters: radiusMeters * 1.01,
    );

    final sectorDocuments = <String, List<DocumentSnapshot>>{};

    final initializedSectors = <String>{};

    final subscriptions = <StreamSubscription<QuerySnapshot>>[];

    bool cancelled = false;

    late StreamController<List<DocumentSnapshot>> controller;

    void emitDrivers() {
      if (cancelled || controller.isClosed) {
        return;
      }

      // Esperar la primera respuesta de todos los sectores.
      if (initializedSectors.length != prefixes.length) {
        return;
      }

      // Evitar conductores duplicados.
      final uniqueDrivers = <String, DocumentSnapshot>{};

      for (final documents in sectorDocuments.values) {
        for (final document in documents) {
          final data = document.data();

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

          final distance = Geolocator.distanceBetween(
            lat,
            lng,
            geopoint.latitude,
            geopoint.longitude,
          );

          if (distance.isFinite && distance <= radiusMeters) {
            uniqueDrivers[document.id] = document;
          }
        }
      }

      controller.add(uniqueDrivers.values.toList());
    }

    controller = StreamController<List<DocumentSnapshot>>(
      onListen: () {
        for (final prefix in prefixes) {
          final query = _ref
              .where(
                'status',
                isEqualTo: 'driver_available',
              )
              .orderBy('position.geohash')
              .startAt([prefix]).endAt(['$prefix\uf8ff']);

          final subscription = query.snapshots().listen(
            (snapshot) {
              if (cancelled || controller.isClosed) {
                return;
              }

              sectorDocuments[prefix] = snapshot.docs;

              initializedSectors.add(prefix);

              emitDrivers();
            },
            onError: (Object error, StackTrace stackTrace) {
              if (!cancelled && !controller.isClosed) {
                controller.addError(error, stackTrace);
              }
            },
          );

          subscriptions.add(subscription);
        }
      },
      onCancel: () async {
        cancelled = true;

        await Future.wait(
          subscriptions.map(
            (subscription) => subscription.cancel(),
          ),
        );

        subscriptions.clear();
        sectorDocuments.clear();
        initializedSectors.clear();
      },
    );

    return controller.stream;
  }

  Stream<DocumentSnapshot> getLocationByIdStream(String id) {
    return _ref.doc(id).snapshots(includeMetadataChanges: true);
  }

  Future<void> delete(String id) {
    return _ref.doc(id).delete();
  }
}
