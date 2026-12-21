
import 'dart:async';
import 'dart:math';
import 'package:apptaxis/helpers/conectivity_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../providers/auth_provider.dart';
import '../../../../providers/client_provider.dart';
import '../../../../providers/geofire_provider.dart';
import '../../../../providers/push_notifications_provider.dart';
import '../../../helpers/snackbar.dart';
import '../../../models/driver.dart';
import '../../../models/price.dart';
import '../../../models/travel_info.dart';
import '../../../providers/driver_provider.dart';
import '../../../providers/price_provider.dart';
import '../../../providers/travel_info_provider.dart';
import 'package:apptaxis/models/client.dart';
import 'package:apptaxis/utils/utilsMap.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import '../../../src/colors/colors.dart';
import '../../../utils/marker_utils.dart';
import '../../travel_map_page/View/travel_map_page.dart';

import 'package:cloud_functions/cloud_functions.dart';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'dart:io';
import 'package:apptaxis/utils/radar_dispatcher.dart';



class TravelInfoController{
  late BuildContext context;
  late PricesProvider _pricesProvider;
  late TravelInfoProvider _travelInfoProvider;
  late MyAuthProvider _authProvider;
  late DriverProvider _driverProvider;
  late GeofireProvider _geofireProvider;
  late PushNotificationsProvider _pushNotificationsProvider;
  late ClientProvider _clientProvider;
  Client? client;
  String? apuntesAlConductor;
  String metodoPago = "Efectivo";
  late Function refresh;
  GlobalKey<ScaffoldState> key = GlobalKey<ScaffoldState>();
  late Completer<GoogleMapController> _mapController = Completer();
  CameraPosition initialPosition = const CameraPosition(
    target: LatLng(4.1461765, -73.641138),
    zoom: 12.0,
  );
  Map<MarkerId, Marker> markers = <MarkerId, Marker>{};
  late String from = "";
  late String to = "";
  late LatLng fromLatlng;
  late LatLng toLatlng;
  LatLngBounds? bounds;
  Set<Polyline> polylines = {};
  List<LatLng> points = List.from([]);
  late BitmapDescriptor fromMarker;
  late BitmapDescriptor toMarker;
  late BitmapDescriptor driverMarker;
  String? min;
  String? km;
  double? total;
  //**para los recargos
  double recargoNocturno = 0;
  double recargoDominical = 0;
  double recargoAeropuerto = 0;
  double recargoYellowWoman = 0;
  int? totalInt;
  double? radioDeBusqueda;
  int distancia = 0;
  String distanciaString = '';
  int duracion = 0;
  String duracionString = '';
  double tiempoEnMinutos = 0;
  List<String> nearbyDrivers = [];
  List<String> nearbyMotorcyclers = [];
  StreamSubscription<List<DocumentSnapshot>>? _streamSubscription;
  StreamSubscription<DocumentSnapshot<Object?>>? _clientInfoSuscription;
  StreamSubscription<DocumentSnapshot<Object?>>? _streamStatusSuscription;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  bool isSendingNotification = false; // Indicador para controlar el envío de notificaciones
  Set<String> notifiedDrivers = <String>{};
  Position? _position;
  bool serviceAccepted = false; // Bandera global para detener notificaciones
  final AudioPlayer _audioPlayer = AudioPlayer();

  // Cambio a Api desde el backend
  final FirebaseFunctions _functions = FirebaseFunctions.instanceFor(region: 'us-central1');

  //para internet
  final ConnectionService connectionService = ConnectionService();

  int contadorApi = 0;

  StreamSubscription? _streamSubscriptionPorteria;

  String? requestId;

  Timer? _timeoutBusqueda;

  DateTime? _deadlineBusqueda;

  bool _isSendingNotifications = false;

  String tipoServicioSolicitado = "";

  bool _permitirStandard = false;

  bool yaIntentoTodosLosVIP = false;
  bool busquedaEspecialAgotada = false;
  bool busquedaEstandarAgotada = false;
  String _solicitudIdActual = '';

  double _radioActual = 0.0;
  double _radioMaximo = 2.0;
  Timer? _timerExpansion;

  // Estado del nuevo radar geográfico.
  List<DocumentSnapshot> _radarUltimosDocumentos = [];

  int _radarRadioActualMetros = 0;
  int _radarRadioMaximoMetros = 0;

  int _radarGeneracion = 0;

  bool _radarProcesando = false;
  bool _radarActualizacionPendiente = false;
  bool _radarSegundaRondaPendiente = false;

  // Control de candidatos por ronda de notificación.
  final Set<String> _radarNotificacionesEnCurso = <String>{};
  final Set<String> _radarConductoresNotificados = <String>{};

  // Control de envíos cuyo resultado no pudo confirmarse.
  final Set<String> _radarEnviosInciertos = <String>{};

  // Control temporal de revalidación de candidatos.
  final Map<String, DateTime> _radarRevalidarDesde =
  <String, DateTime>{};

  Timer? _radarTimerRevalidacion;

  static const Duration _radarIntervaloRevalidacion =
  Duration(seconds: 5);

  static const int _radarIncrementoMetros = 100;

  static const Duration _radarIntervaloExpansion =
  Duration(seconds: 3);
  int tiempoEsperaPorteria = 10;

  bool buscandoConductor = false;

  String mensajeTarjeta = 'Buscando un conductor...'; // Nueva variable
  Timer? timerMensaje45; // Nuevo timer

  //** para calculo de recargos

  bool esAeropuerto = false;
  static const double aeropuertoLat = 4.1643818;
  static const double aeropuertoLng = -73.620984;
  /// 🔥 RADIO EN METROS
  static const double radioAeropuerto = 500;


  bool esYellowWoman = false;
  bool esFestivo = false;


  Future<bool> verificarFestivo() async {

    try {

      final ahora = DateTime.now();

      final fecha =
          "${ahora.year}-"
          "${ahora.month.toString().padLeft(2, '0')}-"
          "${ahora.day.toString().padLeft(2, '0')}";

      final doc = await FirebaseFirestore.instance
          .collection('Festivos')
          .doc(fecha)
          .get();

      print("📅 Verificando festivo: $fecha");
      print("📅 Existe festivo: ${doc.exists}");

      return doc.exists;

    } catch (e) {

      print("❌ Error verificando festivo: $e");

      return false;
    }
  }


  // ✅ listo solo si ya hay ruta y tarifa
  bool get canConfirmTrip {
    final hasRoute = (points.length > 1) || polylines.isNotEmpty;
    final hasFare = (total != null) && (total! > 0);
    return hasRoute && hasFare;
  }

  bool get isCalculatingTrip => !canConfirmTrip;

  Map<String, Map<String, dynamic>> vehiculosCache = {};
  Function(int cantidad)?
  conductoresEncontradosCallback;


  Future<void> init(BuildContext context, Function refresh) async {
    print('🔥 INIT EJECUTADO');
    this.context = context;
    this.refresh = refresh;

    resetVisualTrip();

    _pricesProvider = PricesProvider();
    _travelInfoProvider = TravelInfoProvider();
    _driverProvider = DriverProvider();
    _authProvider = MyAuthProvider();
    _clientProvider = ClientProvider();
    _geofireProvider = GeofireProvider();
    _pushNotificationsProvider = PushNotificationsProvider();

    // Reinicia el Completer del controlador de mapa cada vez que se llama init
    //_mapController = Completer();

    Map<String, dynamic>? arguments = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    await getClientInfo();
    if (arguments != null) {
      from = arguments['from'] ?? "Desconocido";
      to = arguments['to'] ?? "Desconocido";
      fromLatlng = arguments['fromlatlng'];
      toLatlng = arguments['tolatlng'];

      // ✅ Todo lo que requiere internet va aquí
      if(context.mounted){
        await connectionService.checkConnectionAndShowCard(context, () {
          // No pongas await aquí porque el callback es VoidCallback
          Future.microtask(() async {
            updateMap();
            animateCameraToPosition(fromLatlng.latitude, fromLatlng.longitude);
            print('🚀 init() está llamando getGoogleMapsDirections');
            await getGoogleMapsDirections(fromLatlng, toLatlng);
          });
        });
      }
    } else {
      if (kDebugMode) {
        print('Error: Los argumentos son nulos');
      }
    }
  }


  // INIT SOLO PARA PORTERIA
  void initPorteria(BuildContext context, Function refresh) {
    this.context = context;
    this.refresh = refresh;

    _geofireProvider = GeofireProvider();
    _pricesProvider = PricesProvider();
    _driverProvider = DriverProvider();

    _authProvider = MyAuthProvider();
    _pushNotificationsProvider = PushNotificationsProvider();
    _travelInfoProvider = TravelInfoProvider();
  }


  void dispose() {
    buscandoConductor = false;

    _detenerRadarGeografico();

    _timeoutBusqueda?.cancel();
    _timeoutBusqueda = null;

    _clientInfoSuscription?.cancel();
    _streamStatusSuscription?.cancel();

    clearApuntesAlConductor();

    _audioPlayer.dispose();

    km = null;
    min = null;
    total = 0.0;
  }

  Future<void> fitRouteToScreen() async {
    if (!_mapController.isCompleted) return;

    try {
      final controller = await _mapController.future;

      // ✅ Altura real del MAPA (tu mapa ocupa 50% pantalla)
      final mapHeight = MediaQuery.of(context).size.height * 0.50;

      // ✅ 1) Si la distancia es MUY corta → mejor zoom al centro (evita marcadores pegados)
      final distanceMeters = _calculateDistance(fromLatlng, toLatlng); // metros

      if (distanceMeters < 900000) { // 👈 ajusta 150/200/300 a tu gusto
        final center = LatLng(
          (fromLatlng.latitude + toLatlng.latitude) / 2,
          (fromLatlng.longitude + toLatlng.longitude) / 2,
        );

        await controller.animateCamera(
          CameraUpdate.newLatLngZoom(center, 17.0), // 👈 16.5 - 18.0 recomendado
        );

        // ✅ opcional: sube un poquito para que no quede "pegado abajo"
        await controller.animateCamera(
          CameraUpdate.scrollBy(0, -(mapHeight * 0.12)),
        );
        return;
      }

      // ✅ 2) Para distancias normales/largas → bounds con ajustes verticales (tu lógica)
      final swLat0 = math.min(fromLatlng.latitude, toLatlng.latitude);
      final swLng0 = math.min(fromLatlng.longitude, toLatlng.longitude);
      final neLat0 = math.max(fromLatlng.latitude, toLatlng.latitude);
      final neLng0 = math.max(fromLatlng.longitude, toLatlng.longitude);

      double swLat = swLat0, swLng = swLng0, neLat = neLat0, neLng = neLng0;

      final lngSpan = (neLng - swLng).abs();
      final latSpan = (neLat - swLat).abs();

      // ✅ Si la ruta es MUY vertical, agranda el ancho
      if (lngSpan < 0.002 || (latSpan > 0 && (lngSpan / latSpan) < 0.15)) {
        const extra = 0.005; // ajusta: 0.003 a 0.01 según tu ciudad/zoom
        swLng -= extra;
        neLng += extra;
      }

      final bounds = LatLngBounds(
        southwest: LatLng(swLat, swLng),
        northeast: LatLng(neLat, neLng),
      );

      final padding = (mapHeight * 0.12); // px
      await controller.animateCamera(CameraUpdate.newLatLngBounds(bounds, padding));

      // ✅ Scroll hacia arriba para compensar UI / sensación "pegado abajo"
      final yOffset = (mapHeight * 0.18);
      await controller.animateCamera(CameraUpdate.scrollBy(0, -yOffset));

    } catch (e) {
      if (kDebugMode) print('fitRouteToScreen error: $e');
    }
  }

  Future<void> cancelarSolicitudConSeguridad() async {
    final user = _authProvider.getUser();
    if (user == null) return;

    // 1. ANTES DE HACER NADA: Consultamos el estado real en la base de datos
    // Esto es crucial para no borrar un viaje que ya fue aceptado
    final travelDoc = await _travelInfoProvider.getById(user.uid);

    // 2. VALIDACIÓN: ¿El viaje ya cambió de estado mientras estábamos sin internet?
    if (travelDoc != null && travelDoc.status == 'accepted') {
      // ⚠️ ESCENARIO: El conductor aceptó mientras no teníamos internet
      if (context.mounted) {
        Snackbar.showSnackbar(context, "¡El conductor ya aceptó el viaje! Redirigiendo...");

        // Enviamos al cliente a la pantalla del viaje, ignorando su deseo de cancelar
        Navigator.pushNamedAndRemoveUntil(context, 'travel_map', (route) => false);
      }
      return; // Salimos de la función, no cancelamos nada
    }

    // 3. SI LLEGAMOS AQUÍ: El viaje sigue como 'created' o no existe
    // Entonces sí procedemos a cancelar con seguridad
    await _deleteTravelInfo(); // Tu función que borra el doc
    await _actualizarIsTravelingFalse();

    if (context.mounted) {
      Navigator.pop(context); // O a donde necesites volver
    }
  }

  Future<void> _deleteTravelInfo() async {
    try {
      // Asegúrate de que _travelInfoProvider esté inicializado en este controlador
      final user = _authProvider.getUser();
      if (user != null) {
        await _travelInfoProvider.delete(user.uid);
      }
    } catch (e) {
      if (kDebugMode) print('❌ Error al borrar el documento de viaje: $e');
    }
  }

  Future<void> _actualizarIsTravelingFalse() async {
    final user = _authProvider.getUser();
    if (user != null) {
      try {
        // Asegúrate de tener la instancia de _clientProvider aquí también
        await _clientProvider.update({'isTraveling': false}, user.uid);
        refresh();
      } catch (e) {
        if (kDebugMode) print("❌ Error al actualizar isTraveling: $e");
      }
    }
  }



  Future<void> updateMap() async {
    clearMap();

    // =========================================================================
    // 🔥 AJUSTE DINÁMICO DE MARCADORES (Usando MarkerUtils)
    // =========================================================================

    double pixelRatio = MediaQuery.of(context).devicePixelRatio;
    // Usamos tu Helper para mantener la consistencia en toda la app
    fromMarker = await MarkerUtils.getMarkerFromAsset('assets/ubicacion_client.png', pixelRatio, 13.0);
    toMarker = await MarkerUtils.getMarkerFromAsset('assets/marker_destino.png', pixelRatio, 13.0);
    driverMarker = await MarkerUtils.getMarkerFromAsset('assets/marker_taxi.png', pixelRatio, 11.0);
    // =========================================================================
    /// 🔥 SOLO ORIGEN (Si está buscando conductor)
    // =========================================================================
    if (buscandoConductor) {
      addMarker('from', fromLatlng.latitude, fromLatlng.longitude, 'Origen', '', fromMarker);
      refresh();

      await Future.delayed(const Duration(milliseconds: 200));
      await animateCameraToPosition(fromLatlng.latitude, fromLatlng.longitude);
      return;
    }

    // =========================================================================
    /// 🔥 VIAJE NORMAL (Origen + Destino)
    // =========================================================================
    addMarker('from', fromLatlng.latitude, fromLatlng.longitude, 'Origen', '', fromMarker);
    addMarker('to', toLatlng.latitude, toLatlng.longitude, 'Destino', '', toMarker);

    // Cálculo de los límites del mapa para que se vean ambos puntos
    LatLngBounds bounds = LatLngBounds(
      northeast: LatLng(
        fromLatlng.latitude > toLatlng.latitude ? fromLatlng.latitude : toLatlng.latitude,
        fromLatlng.longitude > toLatlng.longitude ? fromLatlng.longitude : toLatlng.longitude,
      ),
      southwest: LatLng(
        fromLatlng.latitude < toLatlng.latitude ? fromLatlng.latitude : toLatlng.latitude,
        fromLatlng.longitude < toLatlng.longitude ? fromLatlng.longitude : toLatlng.longitude,
      ),
    );

    bounds = _extendBounds(bounds, fromLatlng);
    bounds = _extendBounds(bounds, toLatlng);

    if (context.mounted) {
      await fitBounds(bounds, context);
    }
  }


  void clearMap() {
    polylines.clear(); // Limpia todas las polilíneas actuales
    markers.clear();   // Limpia todos los marcadores actuales
  }

  void addMarker(String markerId, double lat, double lng, String title, String content, BitmapDescriptor iconMarker) {
    MarkerId id = MarkerId(markerId);
    Marker marker = Marker(
      markerId: id,
      icon: iconMarker,
      position: LatLng(lat, lng),
      anchor: const Offset(0.5, 0.5),
      infoWindow: InfoWindow(title: title, snippet: content),
    );
    // Añade el marcador al mapa
    markers[id] = marker;
  }


  LatLngBounds _extendBounds(LatLngBounds? bounds, LatLng newPoint) {
    if (bounds == null) {
      return LatLngBounds(northeast: newPoint, southwest: newPoint);
    }
    double minLat = bounds.southwest.latitude < newPoint.latitude ? bounds.southwest.latitude : newPoint.latitude;
    double minLng = bounds.southwest.longitude < newPoint.longitude ? bounds.southwest.longitude : newPoint.longitude;
    double maxLat = bounds.northeast.latitude > newPoint.latitude ? bounds.northeast.latitude : newPoint.latitude;
    double maxLng = bounds.northeast.longitude > newPoint.longitude ? bounds.northeast.longitude : newPoint.longitude;
    const double margin = 0.002; // Ajustar el margen según sea necesario
    return LatLngBounds(
      southwest: LatLng(minLat - margin, minLng - margin),
      northeast: LatLng(maxLat + margin, maxLng + margin),
    );
  }


  // Método para calcular la distancia entre dos LatLng
  double _calculateDistance(LatLng point1, LatLng point2) {
    const double earthRadius = 6371e3; // En metros
    double lat1 = point1.latitude * (3.14159265359 / 180);
    double lat2 = point2.latitude * (3.14159265359 / 180);
    double deltaLat = (point2.latitude - point1.latitude) * (3.14159265359 / 180);
    double deltaLng = (point2.longitude - point1.longitude) * (3.14159265359 / 180);
    double a = sin(deltaLat / 2) * sin(deltaLat / 2) +
        cos(lat1) * cos(lat2) *
            sin(deltaLng / 2) * sin(deltaLng / 2);
    double c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return earthRadius * c; // Distancia en metros
  }

  Future<void> fitBounds(LatLngBounds bounds, BuildContext context) async {
    if (!context.mounted) return;

    await runAfterMapReady((c) async {
      final padding = MediaQuery.of(context).size.height * 0.1;
      await c.animateCamera(CameraUpdate.newLatLngBounds(bounds, padding));
    });
  }

  Future<GoogleMapController?> _waitMapController({int msTimeout = 2500}) async {
    final sw = Stopwatch()..start();

    while (!_mapController.isCompleted && sw.elapsedMilliseconds < msTimeout) {
      await Future.delayed(const Duration(milliseconds: 50));
    }

    if (!_mapController.isCompleted) return null;
    return _mapController.future;
  }


  void guardarTipoServicio(String tipoServicio) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('tipoServicio', tipoServicio);
  }


  void guardarApuntesConductor(String apuntes) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('apuntes_al_conductor', apuntes);
    apuntesAlConductor = apuntes;
  }

  void clearApuntesAlConductor() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('apuntes_al_conductor', "");
    // Actualizar la variable en la memoria
    apuntesAlConductor = "";
  }

  Future<bool> deleteTravelInfo() async {
    try {
      final user = _authProvider.getUser();

      if (user == null) return false;

      final ref = _firestore
          .collection('TravelInfo')
          .doc(user.uid);

      return await _firestore.runTransaction<bool>((transaction) async {
        final snapshot = await transaction.get(ref);

        if (!snapshot.exists) return true;

        final status = snapshot.data()?['status'];

        if (status != 'created' && status != 'no_driver_found') {
          return false;
        }

        transaction.delete(ref);

        return true;
      });
    } catch (e) {
      if (kDebugMode) {
        print('Error al borrar el documento: $e');
      }

      return false;
    }
  }


  Future<void> getClientInfo() async {
    final user = _authProvider.getUser();
    if (user != null) {
      final userId = user.uid;
      Stream<DocumentSnapshot> clientStream = _clientProvider.getByIdStream(userId);
      _clientInfoSuscription = clientStream.listen((DocumentSnapshot document) {
        if (document.exists) {
          client = Client.fromJson(document.data() as Map<String, dynamic>);
          refresh();
        } else {
          if (kDebugMode) {
            print('Error: El documento del cliente no existe.');
          }
        }
      }, onError: (error) {
        if (kDebugMode) {
          print('Error al escuchar los cambios en la información del cliente: $error');
        }
      });
    } else {
      if (kDebugMode) {
        print('Error: Usuario no autenticado.');
      }
    }
  }

  void onMapCreated(GoogleMapController controller) async {
    controller.setMapStyle(utilsMap.mapStyle);

    // ✅ si ya había uno, resetea y guarda el nuevo controller
    if (_mapController.isCompleted) {
      _mapController = Completer<GoogleMapController>();
    }
    _mapController.complete(controller);

    if (kDebugMode) {
      print('🗺️ MAP CREADO NUEVO controller: ${DateTime.now()}');
    }
  }


  Future<void> getGoogleMapsDirections(LatLng from, LatLng to) async {
    contadorApi++;
    print('🧮 API getDirections llamada #$contadorApi | ${DateTime.now()}');
    print('🟢 LLAMANDO API getDirections');
    print('FROM: ${from.latitude}, ${from.longitude}');
    print('TO: ${to.latitude}, ${to.longitude}');
    print('TIMESTAMP: ${DateTime.now()}');
    final ok = await connectionService.hasInternetConnection();
    if (!ok) return;
    try {
      final res = await _functions.httpsCallable('getDirections').call({
        'fromLat': from.latitude,
        'fromLng': from.longitude,
        'toLat': to.latitude,
        'toLng': to.longitude,
        'mode': 'driving',
      });

      final data = Map<String, dynamic>.from(res.data);
      print('✅ RESPUESTA API OK');

      if (data['ok'] != true) {
        if (kDebugMode) print('getDirections failed: $data');
        return;
      }

      final String polylineEncoded = (data['polyline'] ?? '').toString();
      final int distanceMeters = (data['distanceMeters'] ?? 0) as int;
      final int durationSeconds = (data['durationSeconds'] ?? 0) as int;

      // ✅ Actualiza variables que ya usas
      distancia = distanceMeters;
      duracion = durationSeconds;
      tiempoEnMinutos = durationSeconds / 60.0;

      // Formatos tipo “X km” y “Y min”
      final double kmValue = distanceMeters / 1000.0;
      km = '${kmValue.toStringAsFixed(1)} km';

      final int minsValue = (durationSeconds / 60).round();
      min = '$minsValue min';

      distanciaString = km ?? '';
      duracionString = min ?? '';

      // ✅ Calcula tarifa y radio (igual que hoy)
      calcularPrecio();
      obtenerRadiodeBusqueda();

      // ✅ Dibuja polyline usando el encoded
      await setPolylinesFromEncoded(polylineEncoded);

    } catch (e) {
      if (kDebugMode) print('getGoogleMapsDirections (via function) error: $e');
    }
  }

  Future<void> runAfterMapReady(Future<void> Function(GoogleMapController c) action) async {
    // Espera a que el mapa se cree
    final controller = await _waitMapController(msTimeout: 6000);
    if (controller == null) {
      if (kDebugMode) print('❌ runAfterMapReady: controller null');
      return;
    }

    // Espera al primer frame + un tick
    await Future.delayed(const Duration(milliseconds: 300));

    try {
      await action(controller);
    } catch (e) {
      if (kDebugMode) print('❌ runAfterMapReady error: $e');
    }
  }

  Future<void> setPolylinesFromEncoded(String encodedPolyline) async {
    clearMap();
    print('🧭 Dibujando polylines');
    final decoded = PolylinePoints().decodePolyline(encodedPolyline);
    points = decoded.map((p) => LatLng(p.latitude, p.longitude)).toList();

    polylines.clear();
    polylines.add(
      Polyline(
        polylineId: const PolylineId('route'),
        color: Colors.black,
        points: points,
        width: 5,
        startCap: Cap.roundCap,
        endCap: Cap.roundCap,
      ),
    );

    // Marcadores
    addMarker('from', fromLatlng.latitude, fromLatlng.longitude, 'Origen', '', fromMarker);
    addMarker('to', toLatlng.latitude, toLatlng.longitude, 'Destino', '', toMarker);

    refresh();

    // ✅ AHORA sí: encuadra ruta completa
    await Future.delayed(const Duration(milliseconds: 50)); // pequeño “tick” para evitar glitch
    await fitRouteToScreen();
  }


  void resetVisualTrip() {
    markers.clear();
    polylines.clear();
    points = [];
    km = null;
    min = null;
    total = null;
    totalInt = null;
    distancia = 0;
    duracion = 0;
    distanciaString = '';
    duracionString = '';
    // 👇 importante: repinta de inmediato para borrar lo anterior
    refresh();
  }



  void calcularPrecio() async {
    esAeropuerto = detectarAeropuerto();
    esFestivo = await verificarFestivo();

    try {
      final Price price = await _pricesProvider.getAll();

      // ✅ Rol del usuario (por defecto regular)
      final rol = (client?.rol ?? 'regular').toLowerCase().trim();

      // ✅ Valores según rol
      final double valorKm = (rol == 'hotel')
          ? price.theValorKmHotel
          : (rol == 'turismo')
          ? price.theValorKmTurismo
          : price.theValorKmRegular;

      final double valorMin = (rol == 'hotel')
          ? price.theValorMinHotel
          : (rol == 'turismo')
          ? price.theValorMinTurismo
          : price.theValorMinRegular;

      final double tarifaMinima = (rol == 'hotel')
          ? price.theTarifaMinimaHotel.toDouble()
          : (rol == 'turismo')
          ? price.theTarifaMinimaTurismo.toDouble()
          : price.theTarifaMinimaRegular.toDouble();

      // ✅ Declara estas variables (antes no estaban y por eso fallaba)
      double valorKilometro = 0.0;
      double valorMinuto = 0.0;



      // --------- KM ---------
      if (km != null) {
        final double distanciaKm =
        double.parse(km!.split(" ")[0].replaceAll(',', ''));

        // 👇 aquí usas el valorKm del rol (NO el regular)
        valorKilometro = distanciaKm * valorKm;

        // Incrementos según distancia (se aplican igual)
        if (distanciaKm > 100) {
          valorKilometro *= 2.00;
        } else if (distanciaKm > 80) {
          valorKilometro *= 1.80;
        } else if (distanciaKm > 50) {
          valorKilometro *= 1.50;
        } else if (distanciaKm > 40) {
          valorKilometro *= 1.40;
        } else if (distanciaKm > 30) {
          valorKilometro *= 1.30;
        } else if (distanciaKm > 20) {
          valorKilometro *= 1.20;
        }
      }

      // --------- MIN ---------
      if (min != null) {
        final double minutos =
        double.parse(min!.split(" ")[0].replaceAll(',', ''));

        // 👇 aquí usas el valorMin del rol (NO el regular)
        valorMinuto = minutos * valorMin;
      }

      // ✅ Total con dinámica
      // ✅ Total base con dinámica
      total = (valorMinuto + valorKilometro) * price.theDinamica;

      /// 🔥 RECARGOS
      final recargos = calcularRecargos();

      print("💰 RECARGOS: $recargos");

      /// 🔥 SUMAR RECARGOS
      total = total! + recargos;

      // ✅ Redondeo
      total = redondearACentena(total);

      // ✅ Mínima según rol (NO redeclarar)
      total = total?.clamp(tarifaMinima, double.infinity);

      totalInt = total?.toInt();
      refresh();
    } catch (e) {
      if (kDebugMode) {
        print('Error al calcular el precio: $e');
      }
    }
  }


  // new para ajustar roles y tarifas del rol del usuario

  String _rolUsuario() {
    return (client?.rol ?? 'regular').toLowerCase();
  }

  double _valorKmPorRol(Price price) {
    switch (_rolUsuario()) {
      case 'hotel':
        return price.theValorKmHotel;
      case 'turismo':
        return price.theValorKmTurismo;
      default:
        return price.theValorKmRegular;
    }
  }

  double _valorMinPorRol(Price price) {
    switch (_rolUsuario()) {
      case 'hotel':
        return price.theValorMinHotel;
      case 'turismo':
        return price.theValorMinTurismo;
      default:
        return price.theValorMinRegular;
    }
  }

  double _tarifaMinimaPorRol(Price price) {
    switch (_rolUsuario()) {
      case 'hotel':
        return price.theTarifaMinimaHotel.toDouble();
      case 'turismo':
        return price.theTarifaMinimaTurismo.toDouble();
      default:
        return price.theTarifaMinimaRegular.toDouble();
    }
  }

  Future<void> obtenerRadiodeBusqueda() async {
    try {

      Price price = await _pricesProvider.getAll();

      radioDeBusqueda = price.theRadioDeBusqueda;
      _radioMaximo = price.theRadioMaximo ?? 1.2;
      print("📢 [TEST GPS] El radio máximo cargado desde Firestore es: $_radioMaximo km");

      /// 🔥 NUEVO
      tiempoEsperaPorteria =
          price.tiempoEsperaPorteria ?? 10;

      if (kDebugMode) {

        print(
            "**************************"
                "Radio de busqueda: $radioDeBusqueda "
                "**************************"
        );

        print(
            "⏱️ Tiempo espera portería: "
                "$tiempoEsperaPorteria"
        );
      }

      refresh();

    } catch (e) {

      if (kDebugMode) {
        print('Error al obtener el radio de busqueda: $e');
      }
    }
  }

  double? redondearACentena(double? valor) {
    if (valor == null) return null;
    return (valor / 100).ceil() * 100.toDouble();
  }

  bool detectarAeropuerto() {

    final distanciaOrigen = Geolocator.distanceBetween(

      fromLatlng.latitude,
      fromLatlng.longitude,

      aeropuertoLat,
      aeropuertoLng,
    );

    final distanciaDestino = Geolocator.distanceBetween(

      toLatlng.latitude,
      toLatlng.longitude,

      aeropuertoLat,
      aeropuertoLng,
    );

    print("✈️ Distancia origen aeropuerto: $distanciaOrigen");
    print("✈️ Distancia destino aeropuerto: $distanciaDestino");
    print("✈️ RADIO AEROPUERTO: $radioAeropuerto");
    print("✈️ ES AEROPUERTO: ${distanciaOrigen <= radioAeropuerto || distanciaDestino <= radioAeropuerto}");

    return
      distanciaOrigen <= radioAeropuerto ||
          distanciaDestino <= radioAeropuerto;
  }

  double calcularRecargos() {

    /// 🔥 RESET
    recargoNocturno = 0;
    recargoDominical = 0;
    recargoAeropuerto = 0;

    final ahora = DateTime.now();

    /// 🌙 NOCTURNO
    final esNocturno =
        ahora.hour >= 19 || ahora.hour < 6;

    if (esNocturno) {
      recargoNocturno = 1100;
    }

    /// 📅 DOMINGO / FESTIVO
    final esDomingo =
        ahora.weekday == DateTime.sunday;

    if (esDomingo || esFestivo) {
      recargoDominical = 1100;
    }

    /// ✈️ AEROPUERTO
    if (esAeropuerto) {
      recargoAeropuerto = 3000;
    }

    return
      recargoNocturno +
          recargoDominical +
          recargoAeropuerto;
  }


  Future<void> animateCameraToPosition(double latitude, double longitude) async {
    await runAfterMapReady((c) async {
      await c.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(
            bearing: 0,
            target: LatLng(latitude, longitude),
            zoom: 15,
          ),
        ),
      );
    });
  }


  String formatDuration(String durationText) {
    List<String> parts = durationText.split(' ');
    List<String> formattedParts = parts.map((part) {
      switch (part) {
        case 'hours':
          return 'h';
        case 'hour':
          return 'hs';
        case 'mins':
          return 'mins';
        case 'min':
          return 'min';
        default:
          return part;
      }
    }).toList();
    return formattedParts.join(' ');
  }

  String? extractCity(String? fullAddress) {
    if (fullAddress != null) {
      List<String> addressParts = fullAddress.split(',');
      if (addressParts.isNotEmpty) {
        return addressParts[1].trim();
      }
    }
    return null;
  }



  // Verifica que la operación pertenezca a la búsqueda vigente.
  bool _radarEstaVigente(int generacion) {
    return generacion == _radarGeneracion &&
        buscandoConductor &&
        !serviceAccepted &&
        !_tiempoAgotado();
  }

// Invalida la búsqueda anterior y libera sus recursos.
  // Invalida la búsqueda anterior y libera los recursos del radar.
  void _detenerRadarGeografico() {
    _radarGeneracion++;

    _timerExpansion?.cancel();
    _timerExpansion = null;

    _streamSubscription?.cancel();
    _streamSubscription = null;

    timerMensaje45?.cancel();
    timerMensaje45 = null;

    _radarUltimosDocumentos.clear();
    _radarNotificacionesEnCurso.clear();
    _radarConductoresNotificados.clear();
    _radarEnviosInciertos.clear();
    _radarRevalidarDesde.clear();

    _radarTimerRevalidacion?.cancel();
    _radarTimerRevalidacion = null;

    _radarActualizacionPendiente = false;
    _radarSegundaRondaPendiente = false;
    _radarProcesando = false;
  }

// Inicializa los radios utilizando la configuración existente.
  void _inicializarRadiosGeograficos() {
    final radioInicial = radioDeBusqueda ?? 0.7;
    final radioMaximo = _radioMaximo;

    _radarRadioActualMetros =
    radioInicial.isFinite && radioInicial > 0
        ? (radioInicial * 1000).round()
        : 700;

    _radarRadioMaximoMetros =
    radioMaximo.isFinite && radioMaximo > 0
        ? (radioMaximo * 1000).round()
        : 1200;

    if (_radarRadioMaximoMetros < _radarRadioActualMetros) {
      _radarRadioActualMetros = _radarRadioMaximoMetros;
    }

    _radioActual = _radarRadioActualMetros / 1000.0;
  }

  // Amplía el radio localmente sin reiniciar la consulta a Firebase.
  void _programarExpansionRadar(int generacion) {
    _timerExpansion?.cancel();
    _timerExpansion = null;

    if (!_radarEstaVigente(generacion)) return;

    if (_radarRadioActualMetros >= _radarRadioMaximoMetros) {
      return;
    }

    _timerExpansion = Timer(_radarIntervaloExpansion, () {
      _timerExpansion = null;

      if (!_radarEstaVigente(generacion)) return;

      final siguienteRadio =
          _radarRadioActualMetros + _radarIncrementoMetros;

      _radarRadioActualMetros =
      siguienteRadio > _radarRadioMaximoMetros
          ? _radarRadioMaximoMetros
          : siguienteRadio;

      _radioActual = _radarRadioActualMetros / 1000.0;

      print(
        "📡 [RADAR METAX] Expansión local: "
            "$_radarRadioActualMetros metros. "
            "Máximo: $_radarRadioMaximoMetros metros.",
      );

      _radarActualizacionPendiente = true;

      _procesarActualizacionesRadar(generacion);

      _programarExpansionRadar(generacion);
    });
  }

  // Abre una única sesión de búsqueda geográfica.
  void _iniciarSuscripcionRadar(int generacion) {
    if (!_radarEstaVigente(generacion)) return;

    final radioMaximoKm = _radarRadioMaximoMetros / 1000.0;

    print(
      "📡 [RADAR METAX] Iniciando suscripción geográfica. "
          "Radio máximo: $radioMaximoKm km.",
    );

    _streamSubscription = _geofireProvider
        .getNearbyDriversByGeohash(
      fromLatlng.latitude,
      fromLatlng.longitude,
      radioMaximoKm,
    )
        .listen(
          (List<DocumentSnapshot> documentos) {
        if (!_radarEstaVigente(generacion)) return;

        _radarUltimosDocumentos =
        List<DocumentSnapshot>.of(documentos);

        _radarActualizacionPendiente = true;

        _procesarActualizacionesRadar(generacion);
      },
      onError: (Object error, StackTrace stackTrace) {
        if (!_radarEstaVigente(generacion)) return;

        _radarUltimosDocumentos.clear();
        _radarActualizacionPendiente = true;

        _procesarActualizacionesRadar(generacion);

        print(
          "⚠️ [RADAR METAX] Error en suscripción geográfica: $error",
        );
      },
    );
  }

  // Filtra los conductores utilizando el radio activo del radar.
  List<Map<String, dynamic>> _filtrarConductoresRadar() {
    final conductores = <Map<String, dynamic>>[];

    final limiteTiempo = DateTime.now().subtract(
      const Duration(minutes: 20),
    );

    for (final documento in _radarUltimosDocumentos) {
      try {
        final data = documento.data();

        if (data is! Map<String, dynamic>) continue;

        // Solo conductores disponibles.
        if (data['status'] != 'driver_available') continue;

        final posicion = data['position'];

        if (posicion is! Map) continue;

        // Identificar el vehículo publicado por el conductor.
        final vehiculoId = posicion['vehiculoId'];

        if (vehiculoId is! String ||
            vehiculoId.trim().isEmpty) {
          continue;
        }

// Clasificación VIP publicada en Locations.
        final esVIP = data['vip'] == true;

        // Validar antigüedad de la ubicación.
        final updatedAt = posicion['updatedAt'];

        if (updatedAt is! Timestamp) continue;

        if (updatedAt.toDate().isBefore(limiteTiempo)) {
          continue;
        }

        final geopoint = posicion['geopoint'];

        if (geopoint is! GeoPoint) continue;

        // Calcular distancia real en metros.
        final distanciaMetros = Geolocator.distanceBetween(
          fromLatlng.latitude,
          fromLatlng.longitude,
          geopoint.latitude,
          geopoint.longitude,
        );

        if (!distanciaMetros.isFinite ||
            distanciaMetros > _radarRadioActualMetros) {
          continue;
        }

        conductores.add({
          'id': documento.id,
          'vehiculoId': vehiculoId.trim(),
          'vip': esVIP,
          'genero': data['09_Genero'],
          'distance': distanciaMetros / 1000.0,
          'geopoint': geopoint,
          'heading': double.tryParse(
            data['heading']?.toString() ?? '0',
          ) ??
              0.0,
        });
      } catch (e) {
        print(
          "⚠️ [RADAR METAX] Error procesando "
              "conductor ${documento.id}: $e",
        );
      }
    }

    // Ordenar desde el conductor más cercano.
    conductores.sort(
          (a, b) => (a['distance'] as double)
          .compareTo(b['distance'] as double),
    );

    return conductores;
  }

  // Seleccionar candidatos según el servicio solicitado.
  List<Map<String, dynamic>> _seleccionarCandidatosRadar(
      List<Map<String, dynamic>> conductores,
      ) {
    return RadarDispatcher.seleccionarCandidatos(
      conductores,
      tipoServicio: tipoServicioSolicitado,
      permitirStandard: _permitirStandard,
    );
  }

  // Selecciona únicamente candidatos pendientes de notificación.
  List<Map<String, dynamic>> _obtenerCandidatosPendientesRadar(
      List<Map<String, dynamic>> conductores,
      ) {
    final candidatos = _seleccionarCandidatosRadar(conductores);
    final ahora = DateTime.now();

    return candidatos.where((candidato) {
      final id = candidato['id'];

      if (id is! String || id.trim().isEmpty) {
        return false;
      }

      if (_radarNotificacionesEnCurso.contains(id) ||
          _radarConductoresNotificados.contains(id) ||
          _radarEnviosInciertos.contains(id)) {
        return false;
      }

      final revalidarDesde = _radarRevalidarDesde[id];

      if (revalidarDesde != null &&
          ahora.isBefore(revalidarDesde)) {
        return false;
      }

      return true;
    }).toList();
  }

  // Valida los datos actuales del conductor antes de notificarlo.
  Future<Map<String, dynamic>?> _validarCandidatoRadar(
      Map<String, dynamic> candidato,
      int generacion,
      ) async {
    if (!_radarEstaVigente(generacion)) return null;

    final id = candidato['id'];
    final vehiculoId = candidato['vehiculoId'];

    if (id is! String || id.trim().isEmpty) return null;

    if (vehiculoId is! String ||
        vehiculoId.trim().isEmpty) {
      return null;
    }

    final datos = await _driverProvider
        .getDatosParaRadar(id)
        .timeout(const Duration(seconds: 6));

    if (!_radarEstaVigente(generacion)) return null;

    return RadarDispatcher.validarCandidato(
      candidato,
      datos,
    );
  }


  // Actualiza los marcadores y la lista de conductores del radar.
  void _actualizarConductoresRadar(
      List<Map<String, dynamic>> conductores,
      int generacion,
      ) {
    if (!_radarEstaVigente(generacion)) return;

    // Eliminar únicamente los marcadores de conductores.
    markers.removeWhere(
          (key, value) => key.value.startsWith('driver_'),
    );

    final idsConductores = <String>[];

    for (final conductor in conductores) {
      final id = conductor['id'] as String;
      final geopoint = conductor['geopoint'] as GeoPoint;
      final heading = conductor['heading'] as double;

      idsConductores.add(id);

      final markerId = MarkerId('driver_$id');

      markers[markerId] = Marker(
        markerId: markerId,
        position: LatLng(
          geopoint.latitude,
          geopoint.longitude,
        ),
        icon: driverMarker,
        anchor: const Offset(0.5, 0.5),
        rotation: heading.isFinite ? heading : 0.0,
        flat: true,
        zIndex: 2,
      );
    }

    nearbyDrivers = idsConductores;

    conductoresEncontradosCallback?.call(
      nearbyDrivers.length,
    );

    refresh();
  }

  // Valida y notifica un candidato sin esperar la aceptación.
  Future<void> _notificarCandidatoRadar(
      Map<String, dynamic> candidato,
      int generacion,
      ) async {
    if (!_radarEstaVigente(generacion)) return;

    final id = candidato['id'] as String;

    // INICIO FILTRO TEMPORAL DE PRUEBAS
    const conductoresPrueba = <String>{
      'dka103QPiqhk4cWDWBqBKeIzg9n2',
      'jkbnFbEdyzgtJVLWjfhzSJmVMF53',
    };
    if (!conductoresPrueba.contains(id)) return;
// FIN FILTRO TEMPORAL DE PRUEBAS

    if (_radarConductoresNotificados.contains(id) ||
        _radarEnviosInciertos.contains(id)) {
      return;
    }

    if (!_radarNotificacionesEnCurso.add(id)) return;

    bool envioIniciado = false;

    try {
      final validado = await _validarCandidatoRadar(
        candidato,
        generacion,
      );

      if (!_radarEstaVigente(generacion)) return;

      if (validado == null) {
        _radarRevalidarDesde[id] =
            DateTime.now().add(_radarIntervaloRevalidacion);
        return;
      }

      envioIniciado = true;

      final enviado = await sendNotification(
        validado['token'] as String,
        validado['distance'] as double,
        esperarAceptacion: false,
      );

      if (!_radarEstaVigente(generacion)) return;

      _radarRevalidarDesde.remove(id);

      if (enviado) {
        _radarConductoresNotificados.add(id);
      } else {
        _radarEnviosInciertos.add(id);
      }
    } catch (e) {
      if (!_radarEstaVigente(generacion)) return;

      if (envioIniciado) {
        _radarEnviosInciertos.add(id);
        _radarRevalidarDesde.remove(id);
      } else {
        _radarRevalidarDesde[id] =
            DateTime.now().add(_radarIntervaloRevalidacion);
      }

      debugPrint(
        '[RADAR METAX] Error procesando candidato: $id - $e',
      );
    } finally {
      if (generacion == _radarGeneracion) {
        _radarNotificacionesEnCurso.remove(id);
      }
    }
  }

  // Programa la siguiente revalidación pendiente del radar.
  void _programarRevalidacionRadar(int generacion) {
    if (!_radarEstaVigente(generacion)) return;

    _radarTimerRevalidacion?.cancel();
    _radarTimerRevalidacion = null;

    final candidatos = _seleccionarCandidatosRadar(
      _filtrarConductoresRadar(),
    );

    DateTime? siguiente;

    for (final candidato in candidatos) {
      final id = candidato['id'] as String;

      if (_radarConductoresNotificados.contains(id) ||
          _radarNotificacionesEnCurso.contains(id) ||
          _radarEnviosInciertos.contains(id)) {
        continue;
      }

      final fecha = _radarRevalidarDesde[id];

      if (fecha == null) continue;

      if (siguiente == null || fecha.isBefore(siguiente)) {
        siguiente = fecha;
      }
    }

    if (siguiente == null) return;

    final espera = siguiente.difference(DateTime.now());

    _radarTimerRevalidacion = Timer(
      espera.isNegative ? Duration.zero : espera,
          () {
        if (!_radarEstaVigente(generacion)) return;

        _radarTimerRevalidacion = null;
        _radarActualizacionPendiente = true;

        _procesarActualizacionesRadar(generacion);
      },
    );
  }

  // Procesa las actualizaciones pendientes del radar geográfico.
  Future<void> _procesarActualizacionesRadar(int generacion) async {
    if (!_radarEstaVigente(generacion)) return;

    if (_radarProcesando) return;

    _radarProcesando = true;

    try {
      while (_radarActualizacionPendiente &&
          _radarEstaVigente(generacion)) {
        _radarActualizacionPendiente = false;

        if (_radarSegundaRondaPendiente) {
          _radarSegundaRondaPendiente = false;

          _radarConductoresNotificados.clear();

          debugPrint(
            '[RADAR METAX] Iniciando segunda ronda de notificaciones',
          );
        }

        final conductores = _filtrarConductoresRadar();

        if (!_radarEstaVigente(generacion)) return;

        _actualizarConductoresRadar(
          conductores,
          generacion,
        );

        final candidatos =
        _obtenerCandidatosPendientesRadar(conductores);

        await Future.wait(
          candidatos.map(
                (candidato) => _notificarCandidatoRadar(
              candidato,
              generacion,
            ),
          ),
        );

        if (!_radarEstaVigente(generacion)) return;
      }
    } catch (e) {
      print(
        "⚠️ [RADAR METAX] Error procesando radar: $e",
      );
    } finally {
      if (generacion == _radarGeneracion) {
        _radarProcesando = false;

        _programarRevalidacionRadar(generacion);
      }
    }
  }

  void getNearbyDrivers() {
    _detenerRadarGeografico();

    _timeoutBusqueda?.cancel();
    _timeoutBusqueda = null;

    buscandoConductor = true;
    _permitirStandard = false;
    busquedaEspecialAgotada = false;
    busquedaEstandarAgotada = false;

    nearbyDrivers.clear();
    notifiedDrivers.clear();
    _isSendingNotifications = false;
    serviceAccepted = false;

    mensajeTarjeta = 'Buscando un conductor...';
    refresh();

    _deadlineBusqueda =
        DateTime.now().add(const Duration(seconds: 90));

    _inicializarRadiosGeograficos();

    print(
      "🚀 [RADAR METAX] Iniciando búsqueda. Radio: $_radioActual km",
    );

    final generacionBusqueda = _radarGeneracion;

    timerMensaje45 = Timer(const Duration(seconds: 45), () {
      if (!_radarEstaVigente(generacionBusqueda)) return;

      mensajeTarjeta = "INICIANDO UNA NUEVA BÚSQUEDA...";
      refresh();

      _radarSegundaRondaPendiente = true;
      _radarActualizacionPendiente = true;

      _procesarActualizacionesRadar(generacionBusqueda);
    });

    _timeoutBusqueda = Timer(const Duration(seconds: 90), () {
      if (generacionBusqueda != _radarGeneracion || serviceAccepted) return;

      final tipo = tipoServicioSolicitado.trim().toLowerCase();

      busquedaEspecialAgotada =
          tipo == 'vip' || tipo == 'yellowwoman';

      busquedaEstandarAgotada = tipo == 'standard';

      buscandoConductor = false;

      _detenerRadarGeografico();

      _timeoutBusqueda = null;

      print(
        "⏹️ [RADAR METAX] Tiempo máximo de búsqueda alcanzado.",
      );

      refresh();
    });

    _iniciarSuscripcionRadar(generacionBusqueda);

    _programarExpansionRadar(generacionBusqueda);
  }

  void _buscarConductores() {
    // 1. 🛑 FRENO DE MANO
    if (_radioMaximo != null && _radioActual > _radioMaximo!) {
      print("🚫 [RADAR METAX] Se alcanzó y superó el radio máximo de búsqueda ($_radioMaximo km). Deteniendo radar.");
      _timerExpansion?.cancel();
      _streamSubscription?.cancel();
      return;
    }

    print("📡 [RADAR METAX] Buscando conductores con radio: $_radioActual km (Máximo permitido: $_radioMaximo km)");

    _streamSubscription?.cancel();

    Stream<List<DocumentSnapshot>> stream = _geofireProvider.getNearbyDrivers(
      fromLatlng.latitude,
      fromLatlng.longitude,
      _radioActual,
    );

    _streamSubscription = stream.listen((List<DocumentSnapshot> documentList) async {

      /// 🔥 STOP GLOBAL
      if (_tiempoAgotado() || serviceAccepted) {
        print("⏹️ [RADAR METAX] Deteniendo stream por tiempo agotado o servicio aceptado.");
        _timerExpansion?.cancel();
        _streamSubscription?.cancel();
        return;
      }

      /// 🔥 EVITAR múltiples ejecuciones simultáneas si ya estamos despachando notificaciones
      if (_isSendingNotifications) {
        print("⏳ [RADAR METAX] Envío en progreso. Ignorando actualización del stream.");
        return;
      }

      List<Map<String, dynamic>> driversFiltrados = [];

      /// 🔥 LIMPIAR SOLO TAXIS (mantener marcador de cliente)
      markers.removeWhere((key, value) => key.value.startsWith('driver_'));

      // Definimos el límite de tiempo (10 minutos) para evitar conductores "Zombies"
      final limiteTiempo = DateTime.now().subtract(const Duration(minutes: 20));

      for (DocumentSnapshot d in documentList) {
        try {
          Map<String, dynamic> data = d.data() as Map<String, dynamic>;
          Map<String, dynamic> positionData = d.get('position');

          // 1. 🔥 FILTRO DE ESTADO: Solo disponibles
          final status = data['status']?.toString();
          if (status != 'driver_available') {
            continue;
          }

          // 2. 🔥 FILTRO DE TIEMPO: Ignorar si no reporta ubicación hace > 10 min
          final Timestamp? updatedAt = positionData['updatedAt'] as Timestamp?;
          if (updatedAt == null || updatedAt.toDate().isBefore(limiteTiempo)) {
            continue;
          }

          if (positionData.containsKey('geopoint')) {
            GeoPoint geoPoint = positionData['geopoint'];

            double distanceInMeters = Geolocator.distanceBetween(
              fromLatlng.latitude,
              fromLatlng.longitude,
              geoPoint.latitude,
              geoPoint.longitude,
            );

            double distanceInKm = distanceInMeters / 1000;

            if (distanceInKm <= _radioActual) {
              driversFiltrados.add({'id': d.id, 'distance': distanceInKm});

              double rotation = double.tryParse(data['heading']?.toString() ?? '0') ?? 0;

              /// 🔥 MARKER TAXI
              final markerId = MarkerId('driver_${d.id}');
              markers[markerId] = Marker(
                markerId: markerId,
                position: LatLng(geoPoint.latitude, geoPoint.longitude),
                icon: driverMarker,
                anchor: const Offset(0.5, 0.5),
                rotation: rotation,
                flat: true,
                zIndex: 2,
              );
            }
          }
        } catch (e) {
          print("⚠️ Error procesando driver ${d.id}: $e");
        }
      }

      // Ordenar por cercanía real
      driversFiltrados.sort((a, b) => a['distance'].compareTo(b['distance']));
      List<String> driversOrdenados = driversFiltrados.map((e) => e['id'] as String).toList();

      // Identificar quiénes son realmente nuevos en este radio y no han sido notificados
      List<String> nuevosDrivers = driversOrdenados.where((id) => !notifiedDrivers.contains(id)).toList();

      nearbyDrivers = driversOrdenados;

      print("📊 [RADAR METAX] Taxis encontrados en radio de $_radioActual km: ${driversOrdenados.length} | Nuevos por notificar: ${nuevosDrivers.length}");


      // 3. 🔄 CONTROL DE EXPANSIÓN GEOGRÁFICA DE SELECCIÓN
      if (nuevosDrivers.isEmpty) {
        _timerExpansion?.cancel();

        // Validamos si la PRÓXIMA expansión va a violar el tope máximo (1.2 km)
        if (_radioMaximo != null && (_radioActual + 0.1) > _radioMaximo!) {

          // 🛑 VERIFICACIÓN GLOBAL: ¿Aún nos queda tiempo dentro de los 60 segundos?
          if (!_tiempoAgotado()) {
            // 🔄 REINICIO TÁCTICO: Volvemos al radio inicial configurado en tu BD (0.7 km)
            _radioActual = radioDeBusqueda ?? 0.7;
            print("🔄 [RADAR METAX] ¡Tope de $_radioMaximo km alcanzado! Aún queda tiempo global. Reiniciando radar a $_radioActual km...");

            // Volvemos a disparar el ciclo en 3 segundos desde el principio
            _timerExpansion = Timer(const Duration(seconds: 3), () => _buscarConductores());
            refresh();
            return;
          } else {
            // ⏹️ Si el tiempo global de 60s ya se acabó, aquí sí apagamos todo
            print("🛑 [RADAR METAX] Freno final: Se agotó el tiempo de 60 segundos. Deteniendo radar por completo.");
            _streamSubscription?.cancel();
            return;
          }
        }

        // Si no ha llegado al máximo, sigue aumentando de 100 en 100 metros normalmente
        _radioActual += 0.1;
        print("🔁 [RADAR METAX] Incrementando radio a $_radioActual km en 3 segundos...");
        _timerExpansion = Timer(const Duration(seconds: 3), () => _buscarConductores());
        refresh();
        return;
      }

      // Si encontramos conductores, cancelamos cualquier temporizador de expansión activo para darles prioridad
      _timerExpansion?.cancel();
      conductoresEncontradosCallback?.call(driversOrdenados.length);

      // Precargar vehículos en caché
      for (String driverId in nuevosDrivers) {
        try {
          Driver? driver = await _driverProvider.getById(driverId);
          if (driver == null || driver.vehiculoActivoId.isEmpty) continue;

          if (!vehiculosCache.containsKey(driverId)) {
            final doc = await FirebaseFirestore.instance
                .collection('Drivers').doc(driverId).collection('vehiculos').doc(driver.vehiculoActivoId).get();
            if (doc.exists) vehiculosCache[driverId] = doc.data()!;
          }
        } catch (e) {
          print("Error precargando vehículo: $e");
        }
      }

      nearbyDrivers = nearbyDrivers.where((id) => nuevosDrivers.contains(id) || notifiedDrivers.contains(id)).toList();

      // 4. 🚀 DESPACHO CONTROLADO MUTEX (Bloqueo de envío)
      _isSendingNotifications = true;
      print("🚀 [RADAR METAX] Enviando notificaciones push a conductores en rango...");
      try {
        // Pasamos los conductores de este ciclo apuntando al índice correcto
        await _attemptToSendNotification(nearbyDrivers, notifiedDrivers.length);
      } catch (e) {
        print("Error en envío: $e");
      }
      _isSendingNotifications = false;
      refresh();
    });
  }

  bool _tiempoAgotado() {
    if (_deadlineBusqueda == null) return true;
    return DateTime.now().isAfter(_deadlineBusqueda!);
  }

  double getBearing(
      LatLng begin,
      LatLng end,
      ) {

    double lat =
    (begin.latitude - end.latitude).abs();

    double lng =
    (begin.longitude - end.longitude).abs();

    if (begin.latitude < end.latitude &&
        begin.longitude < end.longitude) {

      return degrees(
        atan(lng / lat),
      );
    }

    else if (begin.latitude >= end.latitude &&
        begin.longitude < end.longitude) {

      return (90 -
          degrees(
            atan(lng / lat),
          )) + 90;
    }

    else if (begin.latitude >= end.latitude &&
        begin.longitude >= end.longitude) {

      return degrees(
        atan(lng / lat),
      ) + 180;
    }

    else if (begin.latitude < end.latitude &&
        begin.longitude >= end.longitude) {

      return (90 -
          degrees(
            atan(lng / lat),
          )) + 270;
    }

    return -1;
  }

  double degrees(double radians) {
    return radians * 57.295779513;
  }



  void getNearbyDriversPorteria() {

    serviceAccepted = false;

    /// 🔥 RESET SOLO AL INICIO (CLAVE)
    nearbyDrivers.clear();
    notifiedDrivers.clear();
    _isSendingNotifications = false;

    _deadlineBusqueda = DateTime.now().add(const Duration(seconds: 60));

    /// cancelar timeout anterior
    _timeoutBusqueda?.cancel();

    /// timeout de búsqueda
    _timeoutBusqueda = Timer(const Duration(seconds: 60), () async {

      print("⛔ Tiempo agotado TOTAL");

      _streamSubscriptionPorteria?.cancel();

      if (requestId == null) return;

      final doc = await FirebaseFirestore.instance
          .collection("TravelRequests")
          .doc(requestId)
          .get();

      if (!doc.exists) return;

      final status = doc.data()?["status"];

      if (
      status == "accepted" ||
          status == "driver_on_the_way" ||
          status == "driver_is_waiting" ||
          status == "started"
      ) {
        return;
      }

      if (status == "created") {
        await FirebaseFirestore.instance
            .collection("TravelRequests")
            .doc(requestId)
            .update({
          "status": "no_driver_found"
        });
      }

      /// 🔥 limpiar SOLO al final
      notifiedDrivers.clear();
    });

    /// buscar conductores cercanos
    Stream<List<DocumentSnapshot>> stream = _geofireProvider.getNearbyDrivers(
      fromLatlng.latitude,
      fromLatlng.longitude,
      radioDeBusqueda ?? 1,
    );

    _streamSubscriptionPorteria =
        stream.listen((List<DocumentSnapshot> documentList) async {

          /// 🔥 STOP GLOBAL
          if (_tiempoAgotado() || serviceAccepted) {
            print("⛔ STOP listener porteria");
            return;
          }

          /// 🔥 evitar múltiples ejecuciones
          if (_isSendingNotifications) {

            print("⏳ Envío en progreso, agregando a cola");

            /// 🔥 SOLO agregar nuevos, NO ejecutar envío aún
            List<String> driversStream =
            documentList.map((d) => d.id).toList();

            List<String> nuevosDrivers = driversStream
                .where((id) => !notifiedDrivers.contains(id))
                .toList();

            if (nuevosDrivers.isNotEmpty) {
              print("🆕 (cola) nuevos conductores: ${nuevosDrivers.length}");
              nearbyDrivers.addAll(nuevosDrivers);
            }

            return;
          }

          if (documentList.isEmpty) {
            print("PORTERIA no encontró taxis en este momento");
            return;
          }

          /// 🔥 IDs actuales
          List<String> driversStream =
          documentList.map((d) => d.id).toList();

          /// 🔥 SOLO nuevos
          List<String> nuevosDrivers = driversStream
              .where((id) => !notifiedDrivers.contains(id))
              .toList();

          if (nuevosDrivers.isEmpty) {
            print("PORTERIA sin nuevos conductores");
            return;
          }

          print("🆕 PORTERIA nuevos conductores: ${nuevosDrivers.length}");

          /// 🔥 agregar sin borrar
          nearbyDrivers.addAll(nuevosDrivers);

          /// 🔥 BLOQUEAR
          _isSendingNotifications = true;

          try {
            await _attemptToSendNotificationPorteria(
              nearbyDrivers,
              notifiedDrivers.length,
            );
          } catch (e) {
            print("Error en envío porteria: $e");
          }

          /// 🔥 DESBLOQUEAR
          _isSendingNotifications = false;

        }, onError: (error) {
          print("Error en stream porteria: $error");
        });
  }

  Future<bool> hayConductoresEnRadio() async {

    final stream = _geofireProvider.getNearbyDrivers(
      fromLatlng.latitude,
      fromLatlng.longitude,
      radioDeBusqueda ?? 1,
    );

    final completer = Completer<bool>();

    late StreamSubscription sub;

    sub = stream.listen((List<DocumentSnapshot> docs) {

      sub.cancel();

      if (docs.isEmpty) {
        completer.complete(false);
      } else {
        completer.complete(true);
      }

    });

    return completer.future;
  }

  Future<void> _attemptToSendNotification(List<String> driverIds, int index) async {

    // 🔥 STOP inmediato si ya aceptaron
    if (serviceAccepted) {
      print("🛑 Servicio ya aceptado, deteniendo envíos");
      return;
    }

    print("📊 Intentando drivers desde index: $index | total: ${driverIds.length}");

    if (_tiempoAgotado()) {
      print("⛔ Tiempo global agotado (NORMAL), detener notificaciones");
      notifiedDrivers.clear();
      return;
    }

    if (index >= driverIds.length) {
      print("🏁 Fin de lista de conductores");
      if ((tipoServicioSolicitado ?? "").toLowerCase() == "vip" && !_permitirStandard) {
        yaIntentoTodosLosVIP = true;
        print("⚠️ Ya se intentaron todos los VIP");
      }
      return;
    }

    // 🔥 ARMAR BATCH DE 4
    List<String> batch = [];

    // Se notifican en bloques de hasta 4 conductores en simultáneo
    for (int i = index; i < index + 4 && i < driverIds.length; i++) {
      if (!notifiedDrivers.contains(driverIds[i])) {
        batch.add(driverIds[i]);
        notifiedDrivers.add(driverIds[i]);
      }
    }

    // Si este batch está vacío, saltamos al siguiente bloque de 4 inmediatamente
    if (batch.isEmpty) {
      return await _attemptToSendNotification(driverIds, index + 4);
    }

    if (batch.isNotEmpty) {
      print("🔔 [RADAR METAX] Notificando a este grupo: $batch");
    }

    try {
      // Ejecutamos en paralelo para este grupo de 4
      await Future.wait(
        batch.map((driverId) async {

          // 🔥 STOP dentro del batch si alguien aceptó mientras esperábamos
          if (serviceAccepted) return;

          try {
            if (kDebugMode) print("📡 Enviando notificación a driver: $driverId");

            Driver? driver = await _driverProvider.getById(driverId);
            if (driver == null || driver.token == null || driver.token!.isEmpty) {
              return;
            }

            // 🔥 VALIDACIÓN VIP
            if ((tipoServicioSolicitado ?? "").toLowerCase() == "vip") {
              final vehiculoData = vehiculosCache[driverId];
              if (vehiculoData == null) return;
              final soportaVIP = vehiculoData['vip'] == true;
              if (!_permitirStandard && !soportaVIP) return;
            }

            // 📐 CÁLCULO DISTANCIA REAL
            double distanciaRealConductor = 0.0;
            try {
              final locationDoc = await _firestore.collection('Locations').doc(driverId).get();
              if (locationDoc.exists) {
                final positionData = locationDoc.data()?['position'];
                if (positionData != null && positionData['geopoint'] != null) {
                  GeoPoint geoPoint = positionData['geopoint'];
                  LatLng driverLatLng = LatLng(geoPoint.latitude, geoPoint.longitude);
                  distanciaRealConductor = _calculateDistance(fromLatlng, driverLatLng) / 1000.0;
                }
              }
            } catch (e) {
              distanciaRealConductor = _radioActual;
            }

            // 🔥 LLAMADA CORREGIDA (la lógica de espera ahora vive dentro de sendNotification)
            bool accepted = await sendNotification(driver.token!, distanciaRealConductor);

            if (accepted) {
              print("✅ Driver $driverId ACEPTÓ el servicio");
              serviceAccepted = true;
              _timeoutBusqueda?.cancel();
              _streamSubscription?.cancel();
              notifiedDrivers.clear();
            }

          } catch (e) {
            print("❌ Error individual driver $driverId: $e");
          }
        }),
      );
    } catch (e) {
      print("❌ Error en batch: $e");
    }

    // 🔥 STOP si alguien aceptó durante el Future.wait
    if (serviceAccepted) {
      print("🛑 STOP GLOBAL: servicio aceptado");
      return;
    }

    print("➡️ Batch de 4 finalizado, pasando al siguiente bloque...");

    // 🔥 SIGUIENTE BATCH: Salto de 4 en 4 para avanzar correctamente
    return await _attemptToSendNotification(driverIds, index + 4);
  }

  void permitirStandardManual() async {

    _permitirStandard = true;

    print("🔁 Usuario acepta estándar");

    // 🔥 SOLO eliminar los que NO son VIP
    notifiedDrivers.removeWhere((driverId) {
      final vehiculoData = vehiculosCache[driverId];
      final soportaVIP = vehiculoData?['vip'] == true;

      // 👉 eliminar SOLO los que NO son VIP
      return !soportaVIP;
    });

    if (nearbyDrivers.isNotEmpty) {
      print("🔁 Reintentando manual con estándar");
      await _attemptToSendNotification(nearbyDrivers, 0);
    }
  }

  void playAudio(String audioPath) async {
    print('****************************Reproduciendo audio con objeto _audioPlayer: $_audioPlayer');
    try {
      if (_audioPlayer.playing) {
        await _audioPlayer.stop(); // Detener cualquier reproducción anterior.
      }
      await _audioPlayer.setAsset('asset:$audioPath'); // Establecer el audio a reproducir.
      await _audioPlayer.play(); // Reproducir el audio.
    } catch (e) {
      if (kDebugMode) {
        print('Error al reproducir el audio: $e');
      }
    }
  }



  void _checkDriverResponse() {
    _streamStatusSuscription?.cancel();
    _streamStatusSuscription = null;

    Stream<DocumentSnapshot> stream = _travelInfoProvider.getByIdStream(_authProvider.getUser()!.uid);
    _streamStatusSuscription = stream.listen((DocumentSnapshot document) {
      if (document.exists && document.data() != null) {
        Map<String, dynamic> data = document.data() as Map<String, dynamic>;
        TravelInfo travelInfo = TravelInfo.fromJson(data);

        if (travelInfo.status == 'accepted') {
          serviceAccepted = true;
          buscandoConductor = false;

          _detenerRadarGeografico();

          _timeoutBusqueda?.cancel();
          _timeoutBusqueda = null;

          if(context.mounted){
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (context) => const TravelMapPage()),
                  (route) => false,
            );
          }
        }

        if (travelInfo.status == 'no_driver_found' && _tiempoAgotado()) {

          final tipo = tipoServicioSolicitado.trim().toLowerCase();

          if (tipo == 'vip' || tipo == 'yellowwoman') {
            busquedaEspecialAgotada = true;
            buscandoConductor = false;

            _detenerRadarGeografico();

            _timeoutBusqueda?.cancel();
            _timeoutBusqueda = null;

            refresh();
            return;
          }
          print("🚫 [RADAR METAX] No se encontró conductor. Limpiando interfaz...");

          // 1. 🔥 APAGAMOS EL RADAR LOCAL Y TEMPORIZADORES DE INMEDIATO
          buscandoConductor = false;

          _detenerRadarGeografico();

          _timeoutBusqueda?.cancel();
          _timeoutBusqueda = null;

          // 2. 🔥 LE AVISAMOS A LA VISTA QUE ESTABLEZCA LOS TAXIS EN -1
          // Usaremos el -1 como código secreto para decirle a la vista: "Apaga las ondas ya mismo"
          conductoresEncontradosCallback?.call(-1);

          if (context != null) {
            showDialog(
              context: context!,
              barrierDismissible: false, // Forzar a que interactúe con el botón
              builder: (context) {
                return AlertDialog(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  contentPadding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Image.asset(
                        'assets/metax_logo.png',
                        height: 70,
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        "Sin taxis disponibles",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        "En este momento los conductores estan ocupados 🚕\n\nPuedes intentarlo nuevamente en unos segundos.",
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                  actionsAlignment: MainAxisAlignment.center,
                  actions: [
                    SizedBox(
                      width: double.infinity,
                      child: TextButton(
                        onPressed: () async {
                          // 1. Cerramos el diálogo usando el contexto local del modal
                          if (context != null) {
                            Navigator.pop(context!);
                          }

                          try {
                            // 2. Borramos el documento directamente de Firestore
                            String currentUserId = _authProvider.getUser()!.uid;
                            await _firestore.collection('TravelInfo').doc(currentUserId).delete();
                            print("🗑️ [BD METAX] Solicitud caducada eliminada directamente de Firestore.");
                          } catch (e) {
                            print("⚠️ Error al borrar la solicitud de la BD: $e");
                          }

                          // 3. 🔥 NAVEGACIÓN SEGURA TRADICIONAL UTILIZANDO EL CONTEXTO GLOBAL DEL CONTROLADOR:
                          // Usamos el 'this.context' que guardaste al inicializar el controlador.
                          // NOTA: Si tu ruta de inicio en main.dart se llama diferente (ej: 'client/home'), cámbiala aquí.
                          if (this.context != null) {
                            if(context.mounted){
                              Navigator.pushNamedAndRemoveUntil(
                                this.context,
                                'home',
                                    (route) => false,
                              );
                            }
                          }
                        },
                        child: const Text(
                          "Entendido",
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
          }
        }
      }
    });
  }

  void detenerBusquedaLogica() {
    print(
      "⏹️ [CANCELAR METAX] Deteniendo radar por cancelación.",
    );

    buscandoConductor = false;

    _detenerRadarGeografico();

    _timeoutBusqueda?.cancel();
    _timeoutBusqueda = null;

    _isSendingNotifications = false;
  }


  Future<bool> createTravelInfo({

    required String tipoServicio,

    required int valorVipExtra,

    required int tarifaFinal,

    required String metodoPago,

    required String caracteristicaVehiculo,

    required double recargoNocturno,
    required double recargoDominical,
    required double recargoAeropuerto,
    required double recargoYellowWoman,

    String? promocionId,

    int descuentoPromocion = 0,

    int tarifaOriginal = 0,
  }) async {

    tipoServicioSolicitado = tipoServicio;
    metodoPago = metodoPago;

    final user = _authProvider.getUser();

    if (user == null) {
      return false;
    }

    final clienteDoc = await FirebaseFirestore.instance
        .collection('Clients')
        .doc(user.uid)
        .get();

    final clienteData = clienteDoc.data();

    final statusCliente = clienteData?['status'] ?? '';

    final viajesRealizados =
        clienteData?['19_Viajes'] ?? 0;

    if (
    statusCliente == 'activacion_parcial' &&
        viajesRealizados >= 1
    ) {

      if (context.mounted) {

        showDialog(
          context: context,
          builder: (context) {
            return AlertDialog(

              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),

              title: const Row(
                children: [

                  Icon(
                    Icons.verified_user,
                    color: Colors.orange,
                  ),

                  SizedBox(width: 10),

                  Expanded(
                    child: Text(
                      'Validación pendiente',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),

              content: const Text(
                'Tu cuenta está pendiente de validación final.\n\n'
                    'Uno de nuestros operadores revisará tu información para continuar utilizando Meta X.',
                style: TextStyle(
                  height: 1.4,
                ),
              ),

              actions: [

                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primary,
                  ),
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  child: const Text(
                    'Entendido',
                    style: TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),

              ],
            );
          },
        );
      }

      return false;
    }

    final solicitudId = _firestore.collection('TravelInfo').doc().id;

    final travelInfo = TravelInfo(
      id: user.uid,
      solicitudId: solicitudId,
      status: 'created',
      idDriver: "",
      from: from,
      to: to,
      idTravelHistory: "",
      fromLat: fromLatlng.latitude,
      fromLng: fromLatlng.longitude,
      toLat: toLatlng.latitude,
      toLng: toLatlng.longitude,

      tarifa: tarifaOriginal.toDouble(),

      totalClientePaga:
      tarifaFinal.toDouble(),

      tarifaDescuento:
      descuentoPromocion.toDouble(),

      tarifaInicial:
      tarifaOriginal.toDouble(),

      distancia: distancia.toDouble(),
      tiempoViaje: tiempoEnMinutos,
      horaInicioViaje: null,
      horaSolicitudViaje: Timestamp.now(),
      horaFinalizacionViaje: null,
      apuntes: caracteristicaVehiculo,

      // 🔥 CLIENTE
      tipoServicio: tipoServicio,
      valorVipExtra: valorVipExtra,
      recargoNocturno: recargoNocturno,
      recargoDominical: recargoDominical,
      recargoAeropuerto: recargoAeropuerto,
      recargoYellowWoman: recargoYellowWoman,
      metodoPago: metodoPago,
      caracteristicaVehiculo: caracteristicaVehiculo,
      promocionId: promocionId ?? '',

      // 🔥 VEHÍCULO (vacío hasta que acepten)
      placa: '',
      marca: '',
      color: '',
      tipoVehiculo: '',
      tipoVehiculoServicio: '',

    );

    await _travelInfoProvider.create(travelInfo);

    _solicitudIdActual = solicitudId;

    // 2. 🔥 CONSULTA IN SITU PARA TRAER EL TIEMPO SIN QUEMARLO:
    try {
      // Consultamos el documento de Precios directo a Firestore
      final pricesSnapshot = await FirebaseFirestore.instance
          .collection('Prices')
          .doc('all') // Reemplaza 'all' por el ID de tu documento si se llama diferente
          .get();

      if (pricesSnapshot.exists) {
        // Leemos la llave 'tiempo_busqueda' de la base de datos
        int tiempoBD = pricesSnapshot.data()?['tiempo_busqueda'] ?? 15;

        // Actualizamos el viaje recién creado con el tiempo dinámico de la BD
        await FirebaseFirestore.instance
            .collection('TravelInfo')
            .doc(user.uid)
            .update({
          'tiempo_busqueda': tiempoBD
        });
        print("⏱️ [CONFIG PRECIOS] Tiempo de búsqueda inyectado desde la BD: $tiempoBD segundos");
      }
    } catch (e) {
      print("⚠️ No se pudo inyectar el tiempo dinámico, Android usará el resguardo de 15s: $e");
    }

    _checkDriverResponse();

    return true;
  }

  Future<void> getDriverInfo(String idDriver) async {
  }

  Future<bool> sendNotification(
      String token,
      double distanciaAlConductor, {
        bool esperarAceptacion = true,
      }) async {
    final user = _authProvider.getUser();
    if (user == null) {
      return false;
    }

    // Estimación táctica en ciudad: 2 minutos por cada kilómetro (mínimo 1 min)
    int tiempoEstimadoMinutos = (distanciaAlConductor * 2).round();
    if (tiempoEstimadoMinutos < 1) tiempoEstimadoMinutos = 1;

    // 👑 MAPA DATA BLINDADO CON TELEMETRÍA INDIVIDUAL EN TIEMPO REAL:
    final data = {
      'click_action': 'FLUTTER_NOTIFICATION_CLICK',
      'tipo': 'servicio',
      'tipoSolicitud': (tipoServicioSolicitado ?? '').toLowerCase() == 'porteria'
          ? 'porteria'
          : 'normal',

      'idClient': user.uid,
      'solicitudId': _solicitudIdActual,
      'origin': from,
      'originLat': fromLatlng.latitude.toString(),
      'originLng': fromLatlng.longitude.toString(),
      'destination': to,
      'destinationLat': toLatlng.latitude.toString(),
      'destinationLng': toLatlng.longitude.toString(),
      'tarifa': totalInt.toString(),
      'tipo_servicio': tipoServicioSolicitado,
      'metodo_pago': metodoPago,
      'apuntes': apuntesAlConductor ?? 'Sin apuntes',
      'apuntes_usuario': apuntesAlConductor ?? 'Sin apuntes',

      // 🔥 LAS DOS LÍNEAS QUE PREPARAN TU VENTANA FLOTANTE PREMIUM:
      'distanciaCliente': '${distanciaAlConductor.toStringAsFixed(1)} km',
      'tiempoLlegada': '$tiempoEstimadoMinutos min',
    };

    print("🔥 [PUSH TELEMETRÍA] Despachando a conductor individual: $data");

    try {
      // 1. Enviamos la notificación al conductor
      final enviado = await _pushNotificationsProvider.sendMessage(
        token,
        data,
        timeout: esperarAceptacion
            ? null
            : const Duration(seconds: 6),
      );

      if (!enviado) {
        return false;
      }

      if (!esperarAceptacion) {
        return true;
      }
      if (kDebugMode) {
        print('Notification sent successfully');
      }

      // 2. Usamos un Completer para escuchar cambios en el documento del viaje
      final completer = Completer<bool>();

      // Escuchamos el estado del documento en Firestore
      final sub = FirebaseFirestore.instance
          .collection('TravelInfo')
          .doc(user.uid)
          .snapshots()
          .listen((doc) {
        if (!doc.exists) return;

        final data = doc.data() as Map<String, dynamic>;
        // Si el estado cambia a 'accepted', completamos con true exitosamente
        if (data['status'] == 'accepted') {
          if (!completer.isCompleted) {
            completer.complete(true);
          }
        }
      });

      // 3. Esperamos la confirmación del conductor (13 segundos de espera activa)
      // Usamos 14 segundos de timeout para asegurar que cubrimos los 13s del conductor
      final bool aceptado = await completer.future
          .timeout(const Duration(seconds: 14), onTimeout: () => false);

      // 4. Cancelamos el listener inmediatamente al terminar
      await sub.cancel();

      return aceptado;

    } catch (error) {
      if (kDebugMode) {
        print('Failed to send notification: $error');
      }
      return false;
    }
  }

  //PARA PORTERIA

  Future<bool> sendNotificationPorteria(
      String token,
      double? distanciaAlConductor,
      ) async {

    // 🏢 Misma estimación utilizada en servicios normales
    int? tiempoEstimadoMinutos;

    if (distanciaAlConductor != null) {
      tiempoEstimadoMinutos = (distanciaAlConductor * 2).round();

      if (tiempoEstimadoMinutos < 1) {
        tiempoEstimadoMinutos = 1;
      }
    }
    // 1. Obtener datos iniciales del request
    final doc = await FirebaseFirestore.instance
        .collection("TravelRequests")
        .doc(requestId)
        .get();

    // 2. Construir payload de la notificación
    final datosSolicitud = doc.data();

    if (!doc.exists || datosSolicitud == null) {
      debugPrint('❌ [PORTERIA PUSH] Solicitud no encontrada');
      return false;
    }

    if (datosSolicitud['status'] != 'created') {
      debugPrint('⚠️ [PORTERIA PUSH] Solicitud no disponible');
      return false;
    }

    final data = {
      'click_action': 'FLUTTER_NOTIFICATION_CLICK',
      'tipo': 'servicio',
      'tipoSolicitud': 'porteria',
      'idClient': requestId!,
      'origin': (datosSolicitud['direccion'] ?? from).toString(),
      'originLat': fromLatlng.latitude.toString(),
      'originLng': fromLatlng.longitude.toString(),
      'destination': 'Por definir',
      'tarifa': 'CON TAXÍMETRO',
      'tipo_servicio': 'porteria',
      'metodo_pago': (datosSolicitud['metodoPago'] ?? 'Efectivo').toString(),
      'nombreConjunto': (datosSolicitud['nombreConjunto'] ?? '').toString(),
      'nombrePorteria': (datosSolicitud['nombrePorteria'] ?? '').toString(),
      'barrio': (datosSolicitud['barrio'] ?? '').toString(),
      'caracteristica': (datosSolicitud['caracteristica'] ?? '').toString(),
      'apuntes': (datosSolicitud['caracteristica'] ?? 'Sin apuntes').toString(),
      'apuntes_usuario': (datosSolicitud['caracteristica'] ?? 'Sin apuntes').toString(),
      'tiempo_busqueda': tiempoEsperaPorteria.toString(),
      'distanciaCliente': distanciaAlConductor != null
          ? '${distanciaAlConductor.toStringAsFixed(1)} km'
          : 'No disponible',

      'tiempoLlegada': tiempoEstimadoMinutos != null
          ? '$tiempoEstimadoMinutos min'
          : 'No disponible',
    };

    debugPrint('✅ [PORTERIA PUSH] Datos de solicitud preparados');

    // 3. Enviar mensaje push
    await _pushNotificationsProvider.sendMessage(token, data);

    // 4. Validar tiempo límite global
    int segundosRestantes = _deadlineBusqueda!.difference(DateTime.now()).inSeconds;
    if (segundosRestantes <= 0) {
      print("⛔ Sin tiempo restante (sendNotificationPorteria)");
      return false;
    }

    // 5. Lógica de espera inteligente con Completer
    final completer = Completer<bool>();

    // Escuchamos el documento para saber si el conductor aceptó instantáneamente
    final sub = FirebaseFirestore.instance
        .collection("TravelRequests")
        .doc(requestId)
        .snapshots()
        .listen((snapshot) {
      if (!snapshot.exists) return;

      final status = snapshot.data()?['status'];
      if (status == 'accepted') {
        if (!completer.isCompleted) {
          completer.complete(true);
        }
      }
    });

    // Determinar el tiempo máximo de espera
    int tiempoMaximoEspera = segundosRestantes > tiempoEsperaPorteria
        ? tiempoEsperaPorteria
        : segundosRestantes;

    print("⏱️ PORTERIA esperando hasta $tiempoMaximoEspera segundos para respuesta del conductor");

    // 6. Esperamos a que alguien acepte O que se cumpla el tiempo de espera
    try {
      final bool aceptado = await completer.future.timeout(
        Duration(seconds: tiempoMaximoEspera),
        onTimeout: () => false,
      );

      // 7. Limpiar listener
      await sub.cancel();

      return aceptado;
    } catch (e) {
      await sub.cancel();
      print("❌ Error en espera de respuesta portería: $e");
      return false;
    }
  }

  Future<void> _attemptToSendNotificationPorteria(List<String> driverIds, int index) async {
    // 1. Verificación de parada temprana (evita procesos innecesarios)
    if (serviceAccepted) {
      print("🛑 Servicio ya aceptado, deteniendo secuencia de Portería");
      return;
    }

    // 2. Verificación de tiempo y estado del viaje
    if (_tiempoAgotado()) {
      print("⛔ Tiempo global agotado");
      await _streamSubscriptionPorteria?.cancel();
      _timeoutBusqueda?.cancel();
      return;
    }

    if (requestId == null) return;

    // 3. Validar estado actual del documento (evita seguir si el viaje ya no está disponible)
    final requestDoc = await FirebaseFirestore.instance
        .collection("TravelRequests")
        .doc(requestId)
        .get();

    if (!requestDoc.exists) return;

    final status = requestDoc.data()?["status"] ?? "";
    if (status != "created") {
      print("⛔ STOP GLOBAL: El viaje ya no está en estado 'created' (Estado: $status)");
      return;
    }

    // 4. Fin de lista de conductores
    if (index >= driverIds.length) {
      print("🚫 No hay más conductores disponibles en la lista (PORTERIA)");

      // Solo marcamos 'no_driver_found' si realmente terminamos la lista y nadie aceptó
      if (!serviceAccepted) {
        await FirebaseFirestore.instance
            .collection("TravelRequests")
            .doc(requestId)
            .update({"status": "no_driver_found"});
      }
      return;
    }

    String driverId = driverIds[index];

    // 5. Evitar re-notificar al mismo conductor
    if (notifiedDrivers.contains(driverId)) {
      return await _attemptToSendNotificationPorteria(driverIds, index + 1);
    }

    notifiedDrivers.add(driverId);

    print("📡 PORTERIA → Enviando notificación a: $driverId");

    try {
      Driver? driver = await _driverProvider.getById(driverId);

      // Validar ubicación y actividad reciente
      final locationDoc = await FirebaseFirestore.instance
          .collection("Locations")
          .doc(driverId)
          .get();

      if (!locationDoc.exists || locationDoc.data() == null || !estaActivoRecientemente(locationDoc.data()!)) {
        print("⛔ Driver $driverId inactivo o sin ubicación, saltando...");
        return await _attemptToSendNotificationPorteria(driverIds, index + 1);
      }

      if (driver?.token != null && driver!.token!.isNotEmpty) {

        // 🏢 Calcular distancia utilizando la ubicación ya consultada
        final position = locationDoc.data()?['position'];

        final geoPoint =
        position is Map ? position['geopoint'] : null;

        double? distanciaAlConductor;

        if (geoPoint is GeoPoint) {
          distanciaAlConductor = Geolocator.distanceBetween(
            fromLatlng.latitude,
            fromLatlng.longitude,
            geoPoint.latitude,
            geoPoint.longitude,
          ) / 1000;
        }

        debugPrint(
          '🏢 [PORTERIA] Distancia calculada: ${distanciaAlConductor?.toStringAsFixed(1) ?? "No disponible"} km',
        );

        bool accepted = await sendNotificationPorteria(
          driver.token!,
          distanciaAlConductor,
        );

        if (accepted) {
          serviceAccepted = true;
          _timeoutBusqueda?.cancel();
          _streamSubscriptionPorteria?.cancel();
          print("✅ Servicio aceptado PORTERIA por el driver: $driverId");
          return;
        }
      } else {
        print("⚠️ Driver $driverId sin token, saltando...");
      }
    } catch (e) {
      print("❌ Error en despacho a driver $driverId: $e");
    }

    // 6. Continuar con el siguiente conductor
    return await _attemptToSendNotificationPorteria(driverIds, index + 1);
  }

  //*nuevo para filtrar los conductores no activos antes de enviar notificacion//************************


  bool estaActivoRecientementeDesdeLocation(Map<String, dynamic> data) {
    try {
      final now = DateTime.now();

      // 🔥 OJO: está dentro de position
      final position = data['position'];
      if (position == null) return false;

      final updatedAt = position['updatedAt']?.toDate();
      if (updatedAt == null) return false;

      final minutos = now.difference(updatedAt).inMinutes;

      // 🔥 REGLA: 1 hora = 60 minutos
      return minutos <= 60;

    } catch (e) {
      print("⚠️ Error validando activity location: $e");
      return false;
    }
  }
  //para porterias

  bool estaActivoRecientemente(Map<String, dynamic> data) {
    try {
      final now = DateTime.now();
      final position = data['position'];
      if (position == null) return false;
      final updatedAt = position['updatedAt']?.toDate();
      if (updatedAt == null) return false;

      final minutos = now.difference(updatedAt).inMinutes;

      // 🔥 Actualizado a 60 minutos (1 hora)
      return minutos <= 60;

    } catch (e) {
      print("⚠️ Error validando actividad: $e");
      return false;
    }
  }
}
