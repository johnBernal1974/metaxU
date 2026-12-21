
import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:geocoding/geocoding.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../providers/auth_provider.dart';
import '../../helpers/conectivity_service.dart';
import '../../helpers/session_manager.dart';
import '../../models/promocion.dart';
import '../../providers/client_provider.dart';
import '../../src/colors/colors.dart';
import '../Login_page/login_page.dart';
import 'map_client_controler.dart';

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'dart:convert';
import 'package:shimmer/shimmer.dart';

// Controlador y variables exclusivas para el Autocomplete del Origen ✅

Timer? _debounceFrom;
List<Map<String, String>> _predictionsFrom = [];
bool _loadingPredsFrom = false;
bool _pickingPlaceFrom = false;

class MapClientPage extends StatefulWidget {
  const MapClientPage({super.key});

  @override
  State<MapClientPage> createState() => _MapClientPageState();
}

class _MapClientPageState
    extends State<MapClientPage>
    with TickerProviderStateMixin {
  final ClientMapController _controller = ClientMapController();
  late MyAuthProvider _authProvider;
  late ClientProvider _clientProvider;
  late bool isVisibleCajonBusquedaOrigenDestino = false;
  late bool isVisibleBotonBuscarVehiculo = false;
  late bool isVisibleADondeVamos = true;
  late bool isVisibleiconoLineaVertical = true;
  late bool isVisibleEspacio = true;
  late bool isVisiblePinBusquedaDestino = false;
  late bool isEditingFrom = false;
  late bool isVisibleBotonPinBusquedaDestino = true;
  late bool isVisibleCerrarIconoBuscarenMapa = false;
  late bool isVisibleCajoncambiandoDireccionDestino = false;
  late bool isVisibleTextoEligetuViaje = true;
  late bool fromVisible = true;
  late bool isLoading = true;
  LatLng? selectedToLatLng;
  double iconTop = 0.0;
  final _textController = TextEditingController();
  List<SearchHistoryItem> searchHistory = [];
  bool _historyLoaded = false;

  LatLng? tolatlng;
  final ConnectionService connectionService = ConnectionService();
  LatLng? _ubicacionActual;

  //new autocomplete backend
  Timer? _debounce;
  List<Map<String, String>> _predictions = [];
  bool _loadingPreds = false;
  final FirebaseFunctions _functions = FirebaseFunctions.instanceFor(region: 'us-central1');
  void Function(void Function())? _sheetSetState;
  bool _isSheetOpen = false;
  bool _navigatingAfterPick = false;
  bool _pickingPlace = false;

  List<FavoritePlace> favoritePlaces = [];
  static const String _favKey = 'favorite_places_v1';
  SearchHistoryItem? _lastPickedPlace;

  bool _tapHistorialBloqueado = false;

  final GlobalKey _cajonKey = GlobalKey();
  double bottomMaps = 0;

  List<Promocion> promocionesActivas = [];
  late AnimationController _promoController;

  late Animation<double> _giftScale;

  late Animation<double> _borderGlow;

  late bool isVisibleEditarOrigen = false;
  late bool pinSaltando = false;


  void _safeSheetRepaint() {
    if (!_isSheetOpen) return;
    final s = _sheetSetState;
    if (s == null) return;

    try {
      s(() {});
    } catch (_) {
      // Si el sheet ya murió, cortamos la referencia
      _sheetSetState = null;
      _isSheetOpen = false;
    }
  }

  void _actualizarAlturaCajon() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final context = _cajonKey.currentContext;
      if (context == null) return;

      final box = context.findRenderObject() as RenderBox;
      final altura = box.size.height;

      if (bottomMaps != altura) {
        setState(() {
          bottomMaps = altura;
        });
      }
    });
  }

  @override
  void initState() {
    super.initState();

    _promoController = AnimationController(

      vsync: this,

      duration: const Duration(
        milliseconds: 1200,
      ),
    );

    _giftScale = Tween<double>(
      begin: 1,
      end: 1.16,
    ).animate(
      CurvedAnimation(
        parent: _promoController,
        curve: Curves.easeInOut,
      ),
    );

    _borderGlow = Tween<double>(
      begin: 0.20,
      end: 0.45,
    ).animate(
      CurvedAnimation(
        parent: _promoController,
        curve: Curves.easeInOut,
      ),
    );

    /// 🔥 LOOP
    Future.delayed(
      const Duration(milliseconds: 600),
          () {

        Timer.periodic(
          const Duration(seconds: 3),
              (timer) async {

            if (!mounted) {
              timer.cancel();
              return;
            }

            /// 🔥 PRIMER DESTELLO
            await _promoController.forward();

            await _promoController.reverse();

            /// 🔥 SEGUNDO DESTELLO
            await Future.delayed(
              const Duration(milliseconds: 180),
            );

            if (!mounted) return;

            await _promoController.forward();

            await _promoController.reverse();
          },
        );
      },
    );

    SchedulerBinding.instance.addPostFrameCallback((_) async {
      _authProvider = MyAuthProvider();
      _clientProvider = ClientProvider();

      // 1) Primero valida sesión
      try {
        await SessionManager.loginGuard(collection: 'Clients');
        SessionManager.startHeartbeat(collection: 'Clients');
      } catch (e) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e.toString().contains('Ya hay una sesión activa')
                  ? 'Tu cuenta ya está abierta en otro dispositivo. Cierra sesión allá o espera 1 minuto e intenta de nuevo.'
                  : 'No se pudo validar tu sesión. Intenta nuevamente.',
            ),
          ),
        );

        await _authProvider.signOut();

        if (!mounted) return;
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const LoginPage()),
              (route) => false,
        );
        return; // 👈 importante
      }

      // 2) Si la sesión está OK, ahora sí carga el resto
      if(context.mounted){
        _controller.init(context, refresh);
      }
      _checkConnection();
      checkForUpdate();
      _loadSearchHistory();
      _loadFavorites();
      await _cargarPromociones();
    });
  }


  Future<void> _cargarPromociones() async {

    try {

      /// 🔥 Esperar cliente
      int intentos = 0;

      while (_controller.client == null && intentos < 20) {

        await Future.delayed(
          const Duration(milliseconds: 300),
        );

        intentos++;
      }

      final client = _controller.client;

      if (client == null) return;

      final snapshot = await FirebaseFirestore.instance
          .collection('Promociones')
          .where('activo', isEqualTo: true)
          .get();

      List<Promocion> promos = [];

      for (var doc in snapshot.docs) {

        final promo = Promocion.fromJson(
          doc.id,
          doc.data(),
        );

        bool mostrar = false;

        /// 🎁 PRIMER VIAJE
        if (promo.tipo == 'primer_viaje') {

          mostrar = client.viajes == 0;
        }

        /// 🎂 CUMPLEAÑOS
        else if (promo.tipo == 'cumpleanos') {

          // luego lo hacemos
        }

        /// 🔥 REACTIVACION
        else if (promo.tipo == 'reactivacion') {

          // luego lo hacemos
        }

        if (mostrar) {
          promos.add(promo);
        }
      }

      if (!mounted) return;

      setState(() {
        promocionesActivas = promos;
      });

    } catch (e) {

      if (kDebugMode) {
        print('❌ Error promociones: $e');
      }
    }
  }

  Future<void> _checkConnection() async {
    await connectionService.checkConnectionAndShowCard(context, () {
           setState(() {
      });
    });
  }

  @override
  void dispose() {
    SessionManager.stopHeartbeat();
    _debounce?.cancel();
    _debounceFrom?.cancel();
    _textController.dispose();
    _controller.dispose();
    _promoController.dispose();
    super.dispose();
  }


  Future<void> checkForUpdate() async {
    try {
      AppUpdateInfo updateInfo = await InAppUpdate.checkForUpdate();
      if (kDebugMode) {
        print('Estado de la actualización: ${updateInfo.updateAvailability}');
      }
      if (updateInfo.updateAvailability == UpdateAvailability.updateAvailable) {
        if (kDebugMode) {
          print('¡*****************Actualización disponible!*************');
        }
        await InAppUpdate.performImmediateUpdate();
      } else {
        if (kDebugMode) {
          print('***********************No hay actualizaciones disponibles.****************');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('***************Error al verificar actualizaciones: $e');
      }
    }
  }


  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context, designSize: const Size(375, 812));
    return PopScope(
      canPop: false,
      child: Scaffold(
          extendBodyBehindAppBar: true,
          backgroundColor: grisMapa,
          key: _controller.key,
          drawer: _drawer(),
          body: Stack(
            children: [
              _googleMapsWidget(),

              SafeArea(
                child: Column(
                  children: [
                    _cabeceraFlotante(),

                    Expanded(child: Container()),

                    Align(
                      alignment: Alignment.centerRight,
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: 16.r,
                          bottom: 12.r,
                        ),
                        child: _buttonCenterPosition(),
                      ),
                    ),

                    Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        _letrerosADondeVamos(),
                      ],
                    ),

                    _cajonCambiandoDirecciondeDestino(),
                    _cajonEditarOrigen(),

                  ],
                ),
              ),

              _iconBuscarEnElMapaDestino(),

              // Align(
              //   alignment: Alignment.topRight,
              //   child: _botonBuscarEnElMapaDestino(),
              // ),

              Visibility(
                visible: isLoading,
                child: Container(
                  color: Colors.white.withOpacity(0.8),
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const Text('Cargando...'),
                        SizedBox(height: 10.r),
                        const CircularProgressIndicator(color: gris),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          )
      ),
    );
  }

  Widget _cabeceraFlotante() {
    return Padding(
      padding: EdgeInsets.fromLTRB(16.r, 12.r, 16.r, 0),
      child: SizedBox(
        height: 48.r,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Logo corporativo centrado
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: secundary,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.15),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Image.asset(
                'assets/logo_metax_combinado.png',
                height: 24,
                fit: BoxFit.contain,
              ),
            ),

            // Menú lateral flotante
            Align(
              alignment: Alignment.centerLeft,
              child: Material(
                color: Colors.white,
                elevation: 3,
                shadowColor: Colors.black26,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () {
                    _controller.key.currentState?.openDrawer();
                  },
                  child: SizedBox(
                    width: 46.r,
                    height: 46.r,
                    child: Icon(
                      Icons.menu_rounded,
                      color: negro,
                      size: 25.r,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _letrerosADondeVamos() {

    _actualizarAlturaCajon();

    final bottomSafe = MediaQuery.of(context).padding.bottom;
    final nombres = (_controller.client?.nombres ?? '').trim();
    final primerNombre = nombres.isEmpty
        ? ''
        : nombres.split(RegExp(r'\s+')).first;

    return Visibility(
      visible: isVisibleADondeVamos,
      child: Container(
        key: _cajonKey,
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(30.r),
            topRight: Radius.circular(30.r),
          ),
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              offset: Offset(0, -4.r),
              blurRadius: 20.r,
            ),
          ],
        ),

        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [

            // Indicador superior del panel
            SizedBox(height: 10.r),

            Container(
              width: 36.r,
              height: 4.r,
              decoration: BoxDecoration(
                color: const Color(0xFFDADDE1),
                borderRadius: BorderRadius.circular(10.r),
              ),
            ),

// Encabezado del panel
            Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(18.r, 14.r, 18.r, 4.r),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    primerNombre.isEmpty
                        ? '¡Hola!'
                        : '¡Hola, $primerNombre!',
                    style: TextStyle(
                      fontSize: 24.r,
                      fontWeight: FontWeight.w800,
                      color: negro,
                      letterSpacing: -0.6,
                      height: 1.2,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),

                  SizedBox(height: 4.r),

                  Text(
                    'Tu próximo viaje comienza aquí.',
                    style: TextStyle(
                      fontSize: 13.r,
                      fontWeight: FontWeight.w400,
                      color: Colors.black54,
                    ),
                  ),

                  SizedBox(height: 14.r),

                  Container(

                    padding: const EdgeInsets.symmetric(

                      horizontal: 12,
                      vertical: 10,
                    ),

                    decoration: BoxDecoration(
                      color: const Color(0xFFF4F5F7),
                      borderRadius: BorderRadius.circular(16.r),
                    ),

                    child: Row(

                      children: [

                        /// 📍 ICONO
                        Image.asset(

                          'assets/ubicacion_client.png',

                          height: 18,

                          width: 18,
                        ),

                        const SizedBox(width: 10),


                        Expanded(
                          child: Row(
                            children: [
                              // Contenedor del texto del Origen
                              Expanded(
                                child: GestureDetector(
                                  onTap: () {
                                    connectionService.hasInternetConnection().then((hasConnection) {
                                      if (hasConnection) {
                                        _mostrarCajonDeBusquedaOrigen(context);
                                      } else {
                                        alertSinInternet();
                                      }
                                    });
                                  },
                                  child: Container(
                                    color: Colors.transparent,
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Lugar de recogida',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.black54,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          _controller.from ?? 'Selecciona origen...',
                                          style: TextStyle(
                                            fontSize: 14.r,
                                            fontWeight: FontWeight.w600,
                                            color: negro,
                                            height: 1.3,
                                          ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),

                              // 🔥 NUEVO ICONO: Solo se muestra si el usuario está usando ubicación manual

                              if (_controller.usandoUbicacionManual)
                                Padding(
                                  padding: const EdgeInsets.only(left: 8.0),
                                  child: IconButton(
                                    icon: const Icon(Icons.gps_fixed, color: Colors.green, size: 22),
                                    tooltip: 'Usar mi ubicación real',
                                    onPressed: () {
                                      // 1. Apagamos la bandera manual de inmediato
                                      _controller.usandoUbicacionManual = false;

                                      // 2. Ejecutamos el actualizador nativo de tu controlador.
                                      // Este método ya busca el GPS real, centra la cámara, actualiza el marcador 'client' y pide los taxis cercanos de nuevo.
                                      _controller.updateLocation();

                                      // 3. Forzamos a recalcular el texto de la dirección postal real en base al GPS actual
                                      _controller.setLocationdraggableInfoOrigen(useCameraPosition: false).then((_) {
                                        setState(() {});
                                      });
                                    },
                                  ),
                                ),
                            ],
                          ),
                        ),

                        const SizedBox(width: 10),

                        /// ✏️ EDITAR
                        GestureDetector(

                          onTap: () async {

                            final hasConnection =

                            await connectionService
                                .hasInternetConnection();

                            if (!hasConnection) {

                              alertSinInternet();

                              return;
                            }

                            setState(() {

                              isEditingFrom = true;

                              isVisiblePinBusquedaDestino =
                              true;

                              isVisibleADondeVamos =
                              false;

                              isVisibleEditarOrigen = true;

                              isVisibleBotonPinBusquedaDestino =
                              false;

                              bottomMaps = 300;
                            });
                          },

                          child: Container(

                            width: 38,

                            height: 38,

                            decoration: BoxDecoration(

                              color:
                              grisClaro.withOpacity(0.6),

                              shape: BoxShape.circle,
                            ),

                            child: const Icon(

                              Icons.edit_location_alt,

                              size: 20,

                              color: negro,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                ],
              ),
            ),

            /// ⚪ CONTENIDO BLANCO
            Padding(
              padding: EdgeInsets.fromLTRB(15.r, 10.r, 15.r, bottomSafe * 0.5),
              child: Column(
                children: [

                  /// BUSCADOR + FAVORITOS
                  Row(
                    children: [

                      /// 🔍 A DÓNDE VAMOS
                      Expanded(
                        flex: 3,
                        child: GestureDetector(
                          onTap: () async {
                            final hasConnection =
                            await connectionService.hasInternetConnection();

                            if (!mounted) return;

                            if (!hasConnection) {
                              alertSinInternet();
                              return;
                            }

                            if (!_controller.puedeSolicitarViaje()) return;

                            _onBottomSheetOpened();

                            _mostrarCajonDeBusqueda(
                              context,
                                  (selectedAddress) {},
                            );
                          },
                          child: Container(
                            height: 52.r,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF4F5F7),
                              borderRadius: BorderRadius.circular(16.r),
                              border: Border.all(
                                color: primary,
                                width: 1.5,
                              ),
                            ),
                            padding: EdgeInsets.symmetric(horizontal: 12.r),
                            child: Row(
                              children: [
                                const Icon(Icons.search, color: negro),
                                SizedBox(width: 8.r),
                                const Expanded(
                                  child: Text(
                                    '¿A dónde vamos?',
                                    style: TextStyle(
                                      color: Colors.black,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 16,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      SizedBox(width: 10.r),

                      /// ⭐ FAVORITOS
                      GestureDetector(
                        onTap: () async {
                          await connectionService.checkConnectionAndShowCard(
                            context,
                                () {
                              if (!mounted) return;

                              if (!_controller.puedeSolicitarViaje()) return;

                              _showFavoritesSheet();
                            },
                          );
                        },
                        child: Container(
                          height: 52.r,
                          width: 68.r,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF4F5F7),
                            borderRadius: BorderRadius.circular(16.r),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.star_border_rounded,
                                color: negro,
                                size: 24.r,
                              ),
                              SizedBox(height: 2.r),
                              Text(
                                'Favoritos',
                                style: TextStyle(
                                  fontSize: 10.r,
                                  fontWeight: FontWeight.w600,
                                  color: negro,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 6),

                  /// HISTORIAL
                  _vistaHistorialBusquedas(),
                  if (promocionesActivas.isNotEmpty)
                    _sliderPromociones(),

                  if (promocionesActivas.isNotEmpty)
                    SizedBox(height: 12.r),

                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 🔥 NUEVO SHEET EXCLUSIVO PARA AUTOCOMPLETAR EL ORIGEN ("from")
  Future<void> _mostrarCajonDeBusquedaOrigen(BuildContext context) async {
    _debounceFrom?.cancel();

    setState(() {
      _predictionsFrom = [];
      _loadingPredsFrom = false;
    });

    _isSheetOpen = true;

    await showModalBottomSheet(
      isScrollControlled: true,
      context: context,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            _sheetSetState = setModalState;

            return AnimatedPadding(
              duration: const Duration(milliseconds: 150),
              padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
              child: Container(
                height: MediaQuery.of(context).size.height * 0.75,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
                ),
                child: Padding(
                  padding: EdgeInsets.all(20.r),
                  child: Column(
                    children: [
                      SizedBox(height: 15.r),
                      Text(
                        '¿Dónde te recogemos?',
                        style: TextStyle(fontSize: 18.r, fontWeight: FontWeight.w900, color: negroLetras),
                      ),
                      SizedBox(height: 20.r),

                      // 🔥 Aquí usamos el nuevo widget independiente
                      Container(
                        height: 54.r,
                        decoration: BoxDecoration(
                          color: grisClaro,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: primary, width: 1.5),
                        ),
                        alignment: Alignment.center,
                        child: OrigenTextField(onChanged: _onOrigenChanged),
                      ),

                      if (_loadingPredsFrom)
                        Padding(
                          padding: EdgeInsets.only(top: 15.r),
                          child: const CircularProgressIndicator(),
                        ),

                      if (_predictionsFrom.isNotEmpty)
                        Expanded(
                          child: ListView.separated(
                            itemCount: _predictionsFrom.length,
                            separatorBuilder: (_, __) => const Divider(height: 1),
                            itemBuilder: (_, i) {
                              final p = _predictionsFrom[i];
                              return ListTile(
                                leading: const Icon(Icons.location_on, color: Colors.grey),
                                title: Text(p['description']!, style: TextStyle(fontSize: 13.r), maxLines: 2, overflow: TextOverflow.ellipsis),
                                onTap: () => _selectPredictionFrom(placeId: p['placeId']!, description: p['description']!),
                              );
                            },
                          ),
                        ),

                      SizedBox(height: 20.r),
                      TextButton.icon(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.cancel, color: negro),
                        label: const Text('Cancelar', style: TextStyle(fontWeight: FontWeight.bold)),
                      )
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      _isSheetOpen = false;
      _sheetSetState = null;
      _debounceFrom?.cancel();
    });
  }

  /// 🔥 LÓGICA DE ESCUCHA DE TEXTO PARA EL AUTOCOMPLETADO DE RECOGIDA
  Future<void> _onOrigenChanged(String value) async {
    _debounceFrom?.cancel();
    final q = value.trim();

    if (q.length < 3) {
      _predictionsFrom = [];
      _loadingPredsFrom = false;
      _safeSheetRepaint();
      return;
    }

    _loadingPredsFrom = true;
    _safeSheetRepaint();

    _debounceFrom = Timer(const Duration(milliseconds: 300), () async {
      try {
        final lat = _controller.currentLocation?.latitude;
        final lng = _controller.currentLocation?.longitude;

        final res = await _functions.httpsCallable('placesAutocomplete').call({
          'input': q,
          'country': 'co',
          'lat': lat,
          'lng': lng,
          'radiusMeters': 30000,
        });

        // 🔥 VALIDACIÓN CRÍTICA:
        // Si el sheet ya no está abierto, no intentes actualizar nada
        if (!_isSheetOpen) return;

        final data = Map<String, dynamic>.from(res.data);
        final list = (data['predictions'] as List? ?? []);

        final preds = list.map((e) {
          final m = Map<String, dynamic>.from(e as Map);
          return {
            'placeId': (m['placeId'] ?? '').toString(),
            'description': (m['description'] ?? '').toString(),
          };
        }).where((p) => p['placeId']!.isNotEmpty && p['description']!.isNotEmpty).toList();

        _predictionsFrom = preds;
      } catch (_) {
        _predictionsFrom = [];
      } finally {
        _loadingPredsFrom = false;
        // 🔥 VALIDACIÓN CRÍTICA:
        // Solo intenta repintar si el sheet sigue abierto
        if (_isSheetOpen) {
          _safeSheetRepaint();
        }
      }
    });
  }

  /// 🔥 PROCESAR SELECCIÓN DE LUGAR DE ORIGEN
  Future<void> _selectPredictionFrom({required String placeId, required String description}) async {
    setState(() => _pickingPlaceFrom = true);
    _safeSheetRepaint();

    try {
      final res = await _functions.httpsCallable('placeDetails').call({'placeId': placeId});
      final data = Map<String, dynamic>.from(res.data);

      // Dentro de tu _selectPredictionFrom (en map_client_page.dart)
      if (data['ok'] == true) {
        final lat = (data['lat'] as num).toDouble();
        final lng = (data['lng'] as num).toDouble();
        final targetLatLng = LatLng(lat, lng);

        // 🔥 Si la Cloud Function nos da el nombre comercial ("Hospital..."), lo usamos.
        // Si viene vacío (porque es una calle ordinaria), dejamos la dirección por defecto.
        String nombreLugar = description;
        if (data.containsKey('name') && data['name'] != null && data['name'].toString().isNotEmpty) {
          nombreLugar = data['name'].toString();
        }

        _controller.from = nombreLugar; // 👈 Guardamos el nombre comercial
        _controller.fromlatlng = targetLatLng;
        _controller.initialPosition = CameraPosition(target: targetLatLng, zoom: 16);

        _controller.actualizarPosicionManual();
        setState(() {});

        _controller.mapController.then((googleMap) {
          googleMap.animateCamera(CameraUpdate.newLatLng(targetLatLng));
        });

        Navigator.pop(context);
      }
    } catch (e) {
      if (kDebugMode) print('selectPredictionFrom error: $e');
    } finally {
      setState(() => _pickingPlaceFrom = false);
      _safeSheetRepaint();
    }
  }

  Widget _sliderPromociones() {

    return SizedBox(

      height: 76.r,

      child: PageView.builder(

        controller: PageController(
          viewportFraction: 1.0,
        ),

        itemCount: promocionesActivas.length,

        itemBuilder: (_, index) {

          final promo =
          promocionesActivas[index];

          return _cardPromocion(promo);
        },
      ),
    );
  }

  Widget _cardPromocion(
      Promocion promo,
      ) {

    return GestureDetector(

      onTap: () {
        _mostrarDetallePromocion(promo);
      },

      child: AnimatedBuilder(

        animation: _promoController,

        builder: (_, __) {

          return Container(

            width: double.infinity,

            padding: EdgeInsets.symmetric(
              horizontal: 12.r,
              vertical: 6.r,
            ),

            decoration: BoxDecoration(
              color: const Color(0xFFF0F8F2),
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(
                color: Colors.green.withOpacity(
                  0.15 + (_borderGlow.value * 0.20),
                ),
                width: 1.5,
              ),
            ),

            child: Row(

              children: [

                /// 🎁 ICONO
                Container(

                  height: 50.r,
                  width: 50.r,

                  padding: EdgeInsets.all(7.r),

                  decoration: BoxDecoration(

                    color:
                    primary.withOpacity(0.12),

                    borderRadius:
                    BorderRadius.circular(14.r),
                  ),

                  child: ScaleTransition(

                    scale: _giftScale,

                    child: Image.asset(
                      'assets/${promo.imagen}',
                      fit: BoxFit.contain,
                    ),
                  ),
                ),

                SizedBox(width: 10.r),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        promo.titulo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.r,
                          fontWeight: FontWeight.w700,
                          color: negro,
                        ),
                      ),
                      SizedBox(height: 4.r),
                      Text(
                        'Tienes un bono disponible',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.r,
                          color: const Color(0xFF47805A),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),

                SizedBox(width: 8.r),

                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      NumberFormat.currency(
                        locale: 'es_CO',
                        symbol: '\$',
                        decimalDigits: 0,
                        customPattern: '¤#,##0',
                      ).format(promo.bono),
                      style: TextStyle(
                        fontSize: 22.r,
                        fontWeight: FontWeight.w800,
                        color: Colors.black
                      ),
                    ),
                    SizedBox(height: 3.r),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Ver bono',
                          style: TextStyle(
                            fontSize: 10.r,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF47805A),
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 15.r,
                          color: const Color(0xFF47805A),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _mostrarDetallePromocion(
      Promocion promo,
      ) {

    final formato = NumberFormat.currency(
      locale: 'es_CO',
      symbol: '\$',
      decimalDigits: 0,
    );

    showModalBottomSheet(

      context: context,

      backgroundColor: Colors.transparent,

      isScrollControlled: true,

      builder: (_) {

        return Container(

          padding: EdgeInsets.all(22.r),

          decoration: BoxDecoration(
            color: Colors.white,

            borderRadius: BorderRadius.vertical(
              top: Radius.circular(30.r),
            ),
          ),

          child: Column(
            mainAxisSize: MainAxisSize.min,

            children: [

              Container(
                width: 45,
                height: 5,

                decoration: BoxDecoration(
                  color: Colors.grey.shade300,

                  borderRadius:
                  BorderRadius.circular(20),
                ),
              ),

              SizedBox(height: 20.r),

              Image.asset(
                'assets/${promo.imagen}',
                height: 90.r,
              ),

              SizedBox(height: 15.r),

              Text(
                promo.titulo,

                style: TextStyle(
                  fontSize: 22.r,
                  fontWeight: FontWeight.w900,
                  color: negro,
                ),
              ),

              SizedBox(height: 10.r),

              Text(
                promo.descripcion,

                textAlign: TextAlign.center,

                style: TextStyle(
                  fontSize: 15.r,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),

              SizedBox(height: 15.r),

              Container(

                padding: EdgeInsets.all(16.r),

                decoration: BoxDecoration(
                  color: primary.withOpacity(0.1),

                  borderRadius:
                  BorderRadius.circular(18.r),
                ),

                child: Column(
                  children: [

                    Text(
                      'Valor del bono',

                      style: TextStyle(
                        fontSize: 13.r,
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    SizedBox(height: 5.r),

                    Text(
                      '\$${NumberFormat('#,###', 'es_CO').format(promo.bono)}',

                      style: TextStyle(
                        fontSize: 26.r,
                        fontWeight: FontWeight.w900,
                        color: Colors.black,
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(height: 22.r),

              SizedBox(
                width: double.infinity,

                child: ElevatedButton(

                  onPressed: () {
                    Navigator.pop(context);
                  },

                  style: ElevatedButton.styleFrom(
                    backgroundColor: primary,

                    padding: EdgeInsets.symmetric(
                      vertical: 14.r,
                    ),

                    shape: RoundedRectangleBorder(
                      borderRadius:
                      BorderRadius.circular(18.r),
                    ),
                  ),

                  child: Text(
                    'Entendido',

                    style: TextStyle(
                      fontSize: 15.r,
                      fontWeight: FontWeight.w900,
                      color: Colors.black,
                    ),
                  ),
                ),
              ),

              SizedBox(height: 10.r),
            ],
          ),
        );
      },
    );
  }

  void _showFavoritesSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true, // 👈 permite ocupar todo el ancho correctamente
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) {
        return SafeArea(
          top: false,
          child: Container(
            width: double.infinity, // 👈 ancho completo
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Destinos frecuentes',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),

                const SizedBox(height: 10),

                if (favoritePlaces.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Text('Aún no tienes favoritos guardados.'),
                  )
                else
                  ...favoritePlaces.map(
                        (f) => ListTile(
                      leading: const Icon(
                        Icons.star_rounded,
                        color: Colors.amber,
                      ),
                      title: Text(
                        f.label,
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      subtitle: Text(
                        f.subtitle.isNotEmpty
                            ? '${f.title}, ${f.subtitle}'
                            : f.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      onTap: () async {
                        final hasConnection =
                        await connectionService.hasInternetConnection();

                        if (!hasConnection) {
                          alertSinInternet();
                          return;
                        }

                        final latLng = LatLng(f.lat, f.lng);

                        setState(() {
                          _controller.to = f.subtitle.isNotEmpty
                              ? '${f.title}, ${f.subtitle}'
                              : f.title;

                          _controller.tolatlng = latLng;
                        });

                        Navigator.pop(context);

                        _controller.requestDriver();
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future alertSinInternet (){
    return showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Sin Internet', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),),
          content: const Text('Por favor, verifica tu conexión e inténtalo nuevamente.'),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(); // Cierra el diálogo
              },
              child: const Text('Aceptar'),
            ),
          ],
        );
      },
    );
  }


  Widget _cajonEditarOrigen() {

    final bottomSafe =
        MediaQuery.of(context)
            .padding
            .bottom;

    return Visibility(

      visible:
      isVisibleEditarOrigen,

      child: Container(

        width: double.infinity,

        decoration: BoxDecoration(

          borderRadius:
          BorderRadius.only(

            topLeft:
            Radius.circular(30.r),

            topRight:
            Radius.circular(30.r),
          ),

          color: Colors.white,

          boxShadow: [

            BoxShadow(

              color:
              negro.withOpacity(0.4),

              offset:
              Offset(0, 8.r),

              blurRadius: 9.r,
            ),
          ],
        ),

        child: Column(

          mainAxisSize:
          MainAxisSize.min,

          children: [

            /// 🔥 HEADER
            Container(

              width: double.infinity,

              padding:
              EdgeInsets.symmetric(

                vertical: 16.r,

                horizontal: 20.r,
              ),

              decoration: BoxDecoration(

                color:
                primary.withOpacity(0.7),

                borderRadius:
                BorderRadius.only(

                  topLeft:
                  Radius.circular(30.r),

                  topRight:
                  Radius.circular(30.r),
                ),
              ),

              child: const Text(

                'Corrige tu ubicación actual',

                style: TextStyle(

                  fontSize: 18,

                  fontWeight:
                  FontWeight.w900,

                  color: Colors.black,
                ),

                textAlign:
                TextAlign.center,
              ),
            ),

            /// 🔥 CONTENIDO
            Padding(

              padding:
              EdgeInsets.fromLTRB(

                20,
                20,
                20,
                bottomSafe,
              ),

              child: Column(

                children: [

                  Container(

                    padding:
                    const EdgeInsets.symmetric(

                      horizontal: 20,

                      vertical: 12,
                    ),

                    decoration: BoxDecoration(

                      color: Colors.white,

                      borderRadius:
                      BorderRadius.circular(24),

                      border: Border.all(
                        color: grisMedio,
                      ),
                    ),

                    child: Row(

                      children: [

                        const Icon(

                          Icons.my_location,

                          color: Colors.green,
                        ),

                        const SizedBox(
                          width: 10,
                        ),

                        Expanded(

                          child: Text(

                            _controller.from ?? '',

                            style:
                            const TextStyle(

                              fontSize: 14,

                              color: Colors.black,

                              fontWeight:
                              FontWeight.bold,

                              height: 1.1,
                            ),

                            maxLines: 2,

                            overflow:
                            TextOverflow
                                .ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(
                    height: 15,
                  ),

                  const Text(

                    'Mueve el mapa para ajustar '
                        'el punto exacto donde te '
                        'recogerá el conductor.',

                    textAlign:
                    TextAlign.center,

                    style: TextStyle(

                      fontSize: 13,

                      color: Colors.black54,

                      fontWeight:
                      FontWeight.w600,
                    ),
                  ),

                  const SizedBox(
                    height: 20,
                  ),

                  Row(

                    mainAxisAlignment:
                    MainAxisAlignment
                        .spaceAround,

                    children: [

                      /// 🔥 CONFIRMAR
                      OutlinedButton(

                        onPressed: () {

                          _controller.actualizarPosicionManual();

                          setState(() {

                            isEditingFrom =
                            false;

                            isVisibleEditarOrigen =
                            false;

                            isVisiblePinBusquedaDestino =
                            false;

                            isVisibleBotonPinBusquedaDestino =
                            true;

                            isVisibleADondeVamos =
                            true;

                            bottomMaps =
                            400;
                          });
                        },

                        style:
                        OutlinedButton
                            .styleFrom(

                          side:
                          const BorderSide(

                            color:
                            Colors.green,

                            width: 1.5,
                          ),

                          shape:
                          RoundedRectangleBorder(

                            borderRadius:
                            BorderRadius.circular(
                              10.r,
                            ),
                          ),

                          padding:
                          EdgeInsets.symmetric(

                            horizontal:
                            16.r,

                            vertical:
                            10.r,
                          ),
                        ),

                        child: Row(

                          mainAxisSize:
                          MainAxisSize.min,

                          children: [

                            Icon(

                              Icons
                                  .check_circle_outline,

                              size: 16.r,

                              color:
                              Colors.green,
                            ),

                            SizedBox(
                              width: 6.r,
                            ),

                            Text(

                              'Confirmar',

                              style:
                              TextStyle(

                                color:
                                Colors.black,

                                fontWeight:
                                FontWeight.w700,

                                fontSize:
                                12.r,
                              ),
                            ),
                          ],
                        ),
                      ),

                      /// 🔥 CANCELAR
                      OutlinedButton(

                        onPressed: () {

                          _controller
                              .centerPosition();

                          setState(() {

                            isEditingFrom =
                            false;

                            isVisibleEditarOrigen =
                            false;

                            isVisiblePinBusquedaDestino =
                            false;

                            isVisibleBotonPinBusquedaDestino =
                            true;

                            isVisibleADondeVamos =
                            true;

                            bottomMaps =
                            400;
                          });
                        },

                        style:
                        OutlinedButton
                            .styleFrom(

                          side: BorderSide(

                            color:
                            Colors.red
                                .shade400,

                            width: 1.5,
                          ),

                          shape:
                          RoundedRectangleBorder(

                            borderRadius:
                            BorderRadius.circular(
                              10.r,
                            ),
                          ),

                          padding:
                          EdgeInsets.symmetric(

                            horizontal:
                            16.r,

                            vertical:
                            10.r,
                          ),
                        ),

                        child: Row(

                          mainAxisSize:
                          MainAxisSize.min,

                          children: [

                            Icon(

                              Icons
                                  .cancel_outlined,

                              size: 16.r,

                              color:
                              Colors.red
                                  .shade400,
                            ),

                            SizedBox(
                              width: 6.r,
                            ),

                            Text(

                              'Cancelar',

                              style:
                              TextStyle(

                                color:
                                Colors.red
                                    .shade400,

                                fontWeight:
                                FontWeight.w600,

                                fontSize:
                                12.r,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }


  Widget _cajonCambiandoDirecciondeDestino() {
    final bottomSafe = MediaQuery.of(context).padding.bottom;

    return Visibility(
      visible: isVisibleCajoncambiandoDireccionDestino,
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(30.r),
            topRight: Radius.circular(30.r),
          ),
          color: Colors.white, // 👈 fondo principal blanco
          boxShadow: [
            BoxShadow(
              color: negro.withOpacity(0.4),
              offset: Offset(0, 8.r),
              blurRadius: 9.r,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [

            /// 🔹 HEADER
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(vertical: 16.r, horizontal: 20.r),
              decoration: BoxDecoration(
                color: primary.withOpacity(0.7),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(30.r),
                  topRight: Radius.circular(30.r),
                ),
              ),
              child: const Text(
                'Buscando el lugar de destino en el mapa.',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: Colors.black,
                ),
                textAlign: TextAlign.center,
              ),
            ),

            /// 🔹 CONTENIDO BLANCO
            Padding(
              padding: EdgeInsets.fromLTRB(20, 20, 20, bottomSafe),
              child: Column(
                children: [

                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: grisMedio),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.location_on,
                          color: Colors.green,
                          size: 24,
                        ),
                        const SizedBox(width: 10),

                        Expanded(
                          child: Text(
                            _controller.to ?? '',
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.black,
                              fontWeight: FontWeight.bold,
                              height: 1.1,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [

                      /// CONFIRMAR
                      OutlinedButton(
                        onPressed: () {
                          _controller.centerPosition();

                          setState(() {
                            isVisiblePinBusquedaDestino = false;
                            isVisibleBotonPinBusquedaDestino = true;
                            isVisibleCajoncambiandoDireccionDestino = false;
                            isVisibleADondeVamos = true;
                            bottomMaps = 400;

                            _controller.requestDriver();
                          });
                        },
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.green, width: 1.5),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10.r),
                          ),
                          padding: EdgeInsets.symmetric(
                            horizontal: 16.r,
                            vertical: 10.r,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.check_circle_outline,
                                size: 16.r, color: Colors.green),
                            SizedBox(width: 6.r),
                            Text(
                              'Confirmar',
                              style: TextStyle(
                                color: Colors.black,
                                fontWeight: FontWeight.w700,
                                fontSize: 12.r,
                              ),
                            ),
                          ],
                        ),
                      ),

                      /// CANCELAR
                      OutlinedButton(
                        onPressed: () {
                          _controller.centerPosition();
                          if (!mounted) return;

                          setState(() {
                            bottomMaps = 400;
                            isVisiblePinBusquedaDestino = false;
                            isVisibleCajoncambiandoDireccionDestino = false;
                            isVisibleADondeVamos = true;
                            isVisibleBotonPinBusquedaDestino = true;
                          });
                        },
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                              color: Colors.red.shade400, width: 1.5),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10.r),
                          ),
                          padding: EdgeInsets.symmetric(
                            horizontal: 16.r,
                            vertical: 10.r,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.cancel_outlined,
                                size: 16.r, color: Colors.red.shade400),
                            SizedBox(width: 6.r),
                            Text(
                              'Cancelar',
                              style: TextStyle(
                                color: Colors.red.shade400,
                                fontWeight: FontWeight.w600,
                                fontSize: 12.r,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _googleMapsWidget() {
    return AnimatedPositioned(
      duration: const Duration(milliseconds: 300), // Ajusta la duración de la animación según sea necesario
      top: isVisibleCajonBusquedaOrigenDestino ? 0 : 0,
      left: 0,
      right: 0,
      bottom: bottomMaps,
      child: GoogleMap(
        mapType: MapType.normal,
        padding: const EdgeInsets.only(bottom: 40),
        initialCameraPosition: _controller.initialPosition,

        onMapCreated: (GoogleMapController controller) {
          _controller.onMapCreated(controller);

          if (mounted) {
            setState(() {
              isLoading = false; // ✅ se quita apenas el mapa está listo
            });
          }
        },
        rotateGesturesEnabled: false,
        zoomControlsEnabled: false,
        tiltGesturesEnabled: false,
        markers: !isVisiblePinBusquedaDestino? Set<Marker>.of(_controller.markers.values): {},
        onCameraMove: (position) {

          _controller.initialPosition =
              position;

          if (!pinSaltando) {

            setState(() {

              pinSaltando = true;
            });
          }
        },
        onCameraIdle: () async {
          if (pinSaltando) {

            setState(() {

              pinSaltando = false;
            });
          }
          if (_controller.currentLocation != null) {
            setState(() {
              _ubicacionActual = LatLng(
                _controller.currentLocation!.latitude,
                _controller.currentLocation!.longitude,
              );
              isLoading = false;
            });
          }

          /// 🔥 EDITANDO ORIGEN
          if (isEditingFrom) {

            await _controller
                .setLocationdraggableInfoOrigen(

              useCameraPosition: true,
            );
          }

          /// 🔥 EDITANDO DESTINO
          else if (isVisiblePinBusquedaDestino) {

            await _controller
                .setLocationdraggableInfo();
          }

          /// 🔥 NORMAL GPS
          else {

            await _controller
                .setLocationdraggableInfoOrigen();
          }
        },
      ),
    );
  }

  Widget _drawer() {
    final client = _controller.client;
    final nombre =
    '${client?.nombres ?? ''} ${client?.apellidos ?? ''}'.trim();
    final foto = client?.fotoPerfilUrl ?? '';

    Widget seccion(String titulo) {
      return Padding(
        padding: EdgeInsets.fromLTRB(12.r, 18.r, 12.r, 8.r),
        child: Text(
          titulo,
          style: TextStyle(
            fontSize: 10.r,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.1,
            color: Colors.black45,
          ),
        ),
      );
    }

    Widget opcion({
      required IconData icono,
      required String titulo,
      required VoidCallback onTap,
      bool peligro = false,
    }) {
      final color = peligro
          ? const Color(0xFFB83B3B)
          : negro;

      return Padding(
        padding: EdgeInsets.only(bottom: 4.r),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(14.r),
          child: InkWell(
            borderRadius: BorderRadius.circular(14.r),
            onTap: onTap,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 10.r,
                vertical: 8.r,
              ),
              child: Row(
                children: [
                  Container(
                    width: 40.r,
                    height: 40.r,
                    decoration: BoxDecoration(
                      color: peligro
                          ? const Color(0xFFFFF1F1)
                          : const Color(0xFFF4F5F7),
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Icon(
                      icono,
                      color: color,
                      size: 21.r,
                    ),
                  ),
                  SizedBox(width: 12.r),
                  Expanded(
                    child: Text(
                      titulo,
                      style: TextStyle(
                        fontSize: 14.r,
                        fontWeight: FontWeight.w600,
                        color: color,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: peligro ? color : Colors.black38,
                    size: 20.r,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Drawer(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topRight: Radius.circular(24.r),
          bottomRight: Radius.circular(24.r),
        ),
      ),
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            14.r, 16.r, 14.r, 16.r,
          ),
          children: [
            // Encabezado corporativo
            Row(
              children: [
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.r,
                    vertical: 8.r,
                  ),
                  decoration: BoxDecoration(
                    color: secundary,
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Image.asset(
                    'assets/logo_metax_combinado.png',
                    height: 24.r,
                    fit: BoxFit.contain,
                  ),
                ),
                const Spacer(),
                Material(
                  color: const Color(0xFFF4F5F7),
                  shape: const CircleBorder(),
                  child: IconButton(
                    tooltip: 'Cerrar menú',
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(
                      Icons.close_rounded,
                      color: negro,
                      size: 22.r,
                    ),
                  ),
                ),
              ],
            ),

            SizedBox(height: 22.r),

            // Tarjeta del perfil
            Material(
              color: const Color(0xFFFFF6D5),
              borderRadius: BorderRadius.circular(18.r),
              child: InkWell(
                borderRadius: BorderRadius.circular(18.r),
                onTap: () {
                  _controller.goToProfile();
                },
                child: Padding(
                  padding: EdgeInsets.all(14.r),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 28.r,
                        backgroundColor: Colors.white,
                        backgroundImage: foto.isNotEmpty
                            ? CachedNetworkImageProvider(foto)
                            : null,
                        child: foto.isEmpty
                            ? Icon(
                          Icons.person_outline_rounded,
                          size: 30.r,
                          color: negro,
                        )
                            : null,
                      ),
                      SizedBox(width: 12.r),
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                          CrossAxisAlignment.start,
                          children: [
                            Text(
                              nombre.isEmpty
                                  ? 'Mi cuenta'
                                  : nombre,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 16.r,
                                fontWeight: FontWeight.w800,
                                color: negro,
                                height: 1.2,
                              ),
                            ),
                            SizedBox(height: 5.r),
                            Text(
                              'Ver mi perfil',
                              style: TextStyle(
                                fontSize: 12.r,
                                fontWeight: FontWeight.w500,
                                color: Colors.black54,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 24.r,
                        color: negro,
                      ),
                    ],
                  ),
                ),
              ),
            ),

            seccion('MIS VIAJES'),

            opcion(
              icono: Icons.history_rounded,
              titulo: 'Historial de viajes',
              onTap: _controller.goToHistorialViajes,
            ),

            const Divider(color: Color(0xFFEEEEEE)),

            seccion('AYUDA Y COMUNIDAD'),

            opcion(
              icono: Icons.headset_mic_outlined,
              titulo: 'Contáctanos',
              onTap: _controller.goToContactanos,
            ),

            opcion(
              icono: Icons.share_outlined,
              titulo: 'Compartir aplicación',
              onTap: _controller.goToCompartirAplicacion,
            ),

            opcion(
              icono: Icons.privacy_tip_outlined,
              titulo: 'Políticas de privacidad',
              onTap: () {
                Navigator.pop(context);
                _controller.goToPoliticasDePrivacidad();
              },
            ),

            const Divider(color: Color(0xFFEEEEEE)),

            seccion('MI CUENTA'),

            opcion(
              icono: Icons.logout_rounded,
              titulo: 'Cerrar sesión',
              onTap: () {
                Navigator.pop(context);
                _mostrarAlertDialog(context);
              },
            ),

            opcion(
              icono: Icons.delete_outline_rounded,
              titulo: 'Eliminar cuenta',
              peligro: true,
              onTap: () {
                Navigator.pop(context);
                Future.microtask(() {
                  Navigator.of(context)
                      .pushNamed("eliminar_cuenta");
                });
              },
            ),

            SizedBox(height: 24.r),

            Center(
              child: Text(
                'Tu próximo viaje comienza aquí.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11.r,
                  color: Colors.black38,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void refresh() {
    if (mounted) {
      setState(() {
      });
    }
  }

  Widget _buttonCenterPosition() {
    return Material(
      color: Colors.white,
      elevation: 3,
      shadowColor: Colors.black26,
      borderRadius: BorderRadius.circular(14.r),
      child: InkWell(
        borderRadius: BorderRadius.circular(14.r),
        onTap: _controller.centerPosition,
        child: SizedBox(
          width: 46.r,
          height: 46.r,
          child: Icon(
            Icons.my_location_rounded,
            color: negro,
            size: 23.r,
          ),
        ),
      ),
    );
  }

  void _mostrarAlertDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Cierre de sesión', textAlign: TextAlign.center, style: TextStyle(
              color: negro,
              fontWeight: FontWeight.bold
          ),),
          content: Text('¿En verdad quieres cerrar la sesión?', style: TextStyle(
              fontSize: 16.r
          ),),
          actions: [
            Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: () async {
                      // 1) Cerrar SIEMPRE el diálogo (root)
                      final nav = Navigator.of(context, rootNavigator: true);
                      if (nav.canPop()) nav.pop();

                      // 2) Detén heartbeat + logout Firestore
                      try {
                        SessionManager.stopHeartbeat();
                        await SessionManager.logout(collection: 'Clients');
                      } catch (_) {}

                      // 3) Cierra sesión en Auth
                      await _authProvider.signOut();

                      if (!mounted) return;

                      // 4) Navega al login usando rootNavigator para no quedar “encima” del dialog
                      Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
                        MaterialPageRoute(builder: (_) => const LoginPage()),
                            (route) => false,
                      );
                    },
                    child: Text('Sí', style: TextStyle(
                        fontSize: 16.r, fontWeight: FontWeight.bold, color: negro
                    ),),
                  ),
                  TextButton(
                    onPressed: () {
                      final nav = Navigator.of(context, rootNavigator: true);
                      if (nav.canPop()) nav.pop();
                    },
                    child: Text('No', style: TextStyle(
                        fontSize: 16.r, fontWeight: FontWeight.bold, color: negro
                    ),),
                  ),
                ],
              ),
            )
          ],
        );
      },
    );
  }

  Widget _botonBuscarEnElMapaDestino() {
    return Visibility(
      visible: isVisibleBotonPinBusquedaDestino,
      child: GestureDetector(
        onTap: () async {
          final hasConnection = await connectionService.hasInternetConnection();

          if (hasConnection) {
            if (mounted) {
              setState(() {
                bottomMaps = 300;
                isVisiblePinBusquedaDestino = true;
                isVisibleBotonPinBusquedaDestino = false;
                isVisibleCajoncambiandoDireccionDestino = true;
                isVisibleADondeVamos = false;

                if (isVisiblePinBusquedaDestino) {
                  _controller.setLocationdraggableInfo();
                }
              });
            }
          } else {
            alertSinInternet();
          }
        },
        child: Container(
          height: ScreenUtil().setSp(50),
          width: ScreenUtil().setSp(60),
          margin: const EdgeInsets.only(top: 20),
          padding: const EdgeInsets.all(8),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(24),
              bottomLeft: Radius.circular(24),
            ),
            boxShadow: [
              BoxShadow(
                offset: Offset(5.0, 3.0),
                blurRadius: 20,
                color: gris,
              )
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset(
                'assets/icono_buscar_posicion.png',
                width: 30,
                height: 30,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _iconBuscarEnElMapaDestino() {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Stack(
          children: [
            Positioned(
              top: (constraints.maxHeight - bottomMaps) / 2 - 55,
          left: 0,
          right: 0,
          child: Visibility(
            visible: isVisiblePinBusquedaDestino || isEditingFrom,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              child: GestureDetector(
                onTap: () {
                  _mostrarCajonDeBusqueda(context, (selectedAddress) {
                    setState(() {
                      isVisiblePinBusquedaDestino = false;
                      isVisibleCajonBusquedaOrigenDestino = true;
                      isVisibleTextoEligetuViaje = true;
                      isVisibleBotonBuscarVehiculo = true;
                      isVisibleBotonPinBusquedaDestino = true;
                      isVisibleCajoncambiandoDireccionDestino = false;

                      _controller.to = selectedAddress;
                    });
                  });
                },
                child: Column(

                  mainAxisSize: MainAxisSize.min,

                  children: [

                    /// 🔥 PIN ANIMADO
                    AnimatedContainer(

                      duration:
                      const Duration(
                        milliseconds: 180,
                      ),

                      transform:
                      Matrix4.translationValues(

                        0,

                        pinSaltando
                            ? -14
                            : 0,

                        0,
                      ),

                      decoration: BoxDecoration(

                        shape: BoxShape.circle,

                        boxShadow: [

                          BoxShadow(

                            color:
                            Colors.black.withOpacity(
                              0.25,
                            ),

                            blurRadius: 12,

                            offset: Offset(

                              0,

                              pinSaltando
                                  ? 12
                                  : 6,
                            ),
                          ),
                        ],
                      ),

                      child: const Icon(

                        Icons.location_on,

                        size: 32,

                        color: Colors.black,
                      ),
                    ),

                    /// 🔥 PUNTO EXACTO
                    Container(

                      width: 6,

                      height: 6,

                      decoration: const BoxDecoration(

                        color: Colors.black,

                        shape: BoxShape.circle,
                      ),
                    ),

                    const SizedBox(height: 2),

                    /// 🔥 SOMBRA
                    Container(

                      width: 18,

                      height: 4,

                      decoration: BoxDecoration(

                        color:
                        Colors.black.withOpacity(
                          0.18,
                        ),

                        borderRadius:
                        BorderRadius.circular(20),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
          ],
        );
      },
    );
  }

  Future<void> _mostrarCajonDeBusqueda(
      BuildContext context,
      Function(String) onAddressSelected,
      ) async {
    _onBottomSheetOpened(); // limpia antes de abrir

    await showModalBottomSheet(
      isScrollControlled: true,
      context: context,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            _sheetSetState = setModalState;
            _isSheetOpen = true;

            final bottomInset = MediaQuery.of(context).viewInsets.bottom;

            return AnimatedPadding(
              duration: const Duration(milliseconds: 150),
              padding: EdgeInsets.only(bottom: bottomInset),
              child: Container(
                height: MediaQuery.of(context).size.height * 0.85,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
                ),
                child: _cajonDebusqueda(onAddressSelected),
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      _debounce?.cancel();
      _sheetSetState = null;
      _isSheetOpen = false;

      // Limpia lo visual para que al abrir NO salga lo anterior
      if (mounted) {
        setState(() {
          _predictions = [];
          _loadingPreds = false;
        });
      }
    });
  }

  void _onBottomSheetOpened() {
    _debounce?.cancel();
    _textController.clear();

    if (!mounted) return;
    setState(() {
      _predictions = [];
      _loadingPreds = false;
    });
  }

  void _cerrarBottomSheet(BuildContext context) {
    _saveSearchHistory();
    _debounce?.cancel();

    if (mounted) {
      setState(() {
        _textController.clear();
        _predictions = [];
        _loadingPreds = false;
      });
    }

    // repinta si está abierto (seguro)
    _safeSheetRepaint();

    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }


  Widget _cajonDebusqueda(Function(String) onSelectAddress) {
    return Stack(
      children: [
        SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              SizedBox(height: 45.r),

              Text(
                'Escribe el sitio a donde vamos',
                style: TextStyle(
                  fontSize: 18.r,
                  fontWeight: FontWeight.w900,
                  color: negroLetras,
                ),
                textAlign: TextAlign.center,
              ),

              SizedBox(height: 10.r),

              Container(
                padding: EdgeInsets.all(5.r),
                margin: EdgeInsets.only(left: 10.r, right: 10.r),
                decoration: BoxDecoration(
                  color: blancoCards,
                  borderRadius: const BorderRadius.all(Radius.circular(1)),
                  boxShadow: [
                    BoxShadow(
                      color: gris,
                      offset: Offset(1, 1.r),
                      blurRadius: 6.r,
                    )
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        Column(
                          children: [
                            Visibility(
                              visible: isVisibleiconoLineaVertical,
                              child: Column(
                                children: [
                                  Image.asset(
                                    'assets/ubicacion_client.png',
                                    height: 25.r,
                                    width: 15.r,
                                  ),
                                  Container(
                                    color: negroLetras,
                                    width: 1,
                                    height: 65,
                                  ),
                                ],
                              ),
                            ),
                            Image.asset(
                              'assets/marker_destino.png',
                              height: 25.r,
                              width: 20.r,
                            ),
                          ],
                        ),

                        Expanded(
                          child: Column(
                            children: [
                              Container(
                                margin: EdgeInsets.only(left: 5.r, right: 10.r),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(width: 5),

                                    Text(
                                      'Origen',
                                      style: TextStyle(
                                        color: negroLetras,
                                        fontSize: 12.r,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),

                                    Container(
                                      margin: EdgeInsets.only(top: 10.r),
                                      width: MediaQuery.of(context).size.width.round() * 0.80,
                                      child: GestureDetector(
                                        onTap: () {},
                                        child: Container(
                                          padding: EdgeInsets.only(
                                            left: 8.r,
                                            top: 10.r,
                                            bottom: 10.r,
                                          ),
                                          decoration: BoxDecoration(
                                            color: blanco,
                                            borderRadius: BorderRadius.circular(24),
                                            border: Border.all(color: primary),
                                            boxShadow: [
                                              BoxShadow(
                                                color: primary.withOpacity(0.3),
                                                offset: const Offset(0, 2),
                                                blurRadius: 4,
                                              ),
                                            ],
                                          ),
                                          child: Text(

                                            _controller.from ?? '',

                                            style: TextStyle(

                                              fontSize: 11,

                                              color:
                                              Colors.grey.shade700,

                                              fontWeight:
                                              FontWeight.w600,
                                            ),

                                            maxLines: 2,

                                            overflow:
                                            TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              if (isVisibleEspacio) SizedBox(height: 10.r),

                              Container(
                                margin: EdgeInsets.only(left: 5.r, right: 10.r, bottom: 10.r),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(width: 5),
                                    Text(
                                      'Destino',
                                      style: TextStyle(
                                        color: negroLetras,
                                        fontSize: 12.r,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),

                                    SizedBox(
                                      width: MediaQuery.of(context).size.width.round() * 0.80,
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Container(
                                            height: 50.r,
                                            margin: EdgeInsets.only(top: 10.r),
                                            decoration: BoxDecoration(
                                              color: grisClaro,
                                              borderRadius: BorderRadius.circular(24),
                                              border: Border.all(color: grisMedio),
                                            ),
                                            alignment: Alignment.center,
                                            child: TextField(
                                              autofocus: true,
                                              controller: _textController,
                                              textCapitalization: TextCapitalization.sentences,
                                              cursorColor: Colors.black,
                                              maxLines: 1,
                                              decoration: InputDecoration(
                                                hintText: 'Escribe el destino…',
                                                hintStyle: TextStyle(fontSize: 12.r),
                                                border: InputBorder.none,
                                                contentPadding: EdgeInsets.symmetric(
                                                  horizontal: 12.r,
                                                ),
                                              ),
                                              onChanged: _onDestinoChanged,
                                            ),

                                          ),

                                          if (_loadingPreds)
                                            Padding(
                                              padding: EdgeInsets.only(top: 8.r),
                                              child: const SizedBox(
                                                height: 18,
                                                width: 18,
                                                child: CircularProgressIndicator(strokeWidth: 2),
                                              ),
                                            ),

                                          if (_predictions.isNotEmpty)
                                            Container(
                                              margin: EdgeInsets.only(top: 8.r),
                                              height: 220.r,
                                              decoration: BoxDecoration(
                                                color: Colors.white,
                                                borderRadius: BorderRadius.circular(12),
                                                border: Border.all(color: grisMedio),
                                              ),
                                              child: ListView.separated(
                                                itemCount: _predictions.length,
                                                separatorBuilder: (_, __) => const Divider(height: 1),
                                                itemBuilder: (_, i) {
                                                  final p = _predictions[i];

                                                  return ListTile(
                                                    dense: true,
                                                    title: Text(
                                                      p['description']!,
                                                      style: TextStyle(fontSize: 12.r),
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                    ),

                                                    // ✅ Bloquear taps mientras está procesando selección
                                                    enabled: !_pickingPlace,
                                                    onTap: _pickingPlace
                                                        ? null
                                                        : () => _selectPrediction(
                                                      placeId: p['placeId']!,
                                                      description: p['description']!,
                                                    ),
                                                  );
                                                },
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 12),

                                    GestureDetector(

                                      onTap: () async {

                                        final hasConnection =

                                        await connectionService
                                            .hasInternetConnection();

                                        if (!hasConnection) {

                                          alertSinInternet();

                                          return;
                                        }

                                        if (!mounted) return;

                                        Navigator.pop(context);

                                        setState(() {

                                          bottomMaps = 300;

                                          isVisiblePinBusquedaDestino =
                                          true;

                                          isVisibleBotonPinBusquedaDestino =
                                          false;

                                          isVisibleCajoncambiandoDireccionDestino =
                                          true;

                                          isVisibleADondeVamos =
                                          false;
                                        });
                                      },

                                      child: Container(

                                        padding: const EdgeInsets.symmetric(

                                          horizontal: 14,
                                          vertical: 12,
                                        ),

                                        decoration: BoxDecoration(

                                          color: Colors.white,

                                          borderRadius:
                                          BorderRadius.circular(18),

                                          border: Border.all(
                                            color: Colors.grey.shade300,
                                          ),

                                          boxShadow: [

                                            BoxShadow(

                                              color:
                                              Colors.black.withOpacity(
                                                0.04,
                                              ),

                                              blurRadius: 5,

                                              offset: const Offset(0, 2),
                                            ),
                                          ],
                                        ),

                                        child: const Row(

                                          children: [

                                            Icon(

                                              Icons.map_outlined,

                                              color: negro,
                                            ),

                                            SizedBox(width: 10),

                                            Expanded(

                                              child: Column(

                                                crossAxisAlignment:
                                                CrossAxisAlignment.start,

                                                children: [

                                                  Text(

                                                    '¿No encuentras '
                                                        'el lugar exacto?',

                                                    style: TextStyle(

                                                      fontSize: 12,

                                                      color: Colors.grey,

                                                      fontWeight:
                                                      FontWeight.w600,
                                                    ),
                                                  ),

                                                  SizedBox(height: 2),

                                                  Row(

                                                    children: [

                                                      Icon(

                                                        Icons.location_on,

                                                        size: 18,

                                                        color: Colors.black,
                                                      ),

                                                      SizedBox(width: 4),

                                                      Text(

                                                        'Buscar en el mapa',

                                                        style: TextStyle(

                                                          fontWeight:
                                                          FontWeight.w900,

                                                          color: negro,

                                                          fontSize: 14,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ],
                                              ),
                                            ),

                                            Icon(

                                              Icons.arrow_forward_ios_rounded,

                                              size: 16,

                                              color: Colors.black45,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              Container(
                margin: EdgeInsets.only(top: 10.r, bottom: 10.r, right: 15.r),
                alignment: Alignment.topRight,
                child: GestureDetector(
                  onTap: _pickingPlace ? null : () => _cerrarBottomSheet(context),
                  child: Container(
                    margin: EdgeInsets.only(top: 15.r, right: 10.r),
                    width: 80.r,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Icon(Icons.cancel_rounded, size: 20.r),
                        const Text(
                          'Cerrar',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        // ✅ OVERLAY de carga al seleccionar un lugar (bloquea interacción)
        if (_pickingPlace)
          Positioned.fill(
            child: Container(
              color: Colors.white.withOpacity(0.65),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(),
                    SizedBox(height: 10.r),
                    Text(
                      'Cargando destino…',
                      style: TextStyle(
                        fontSize: 13.r,
                        fontWeight: FontWeight.w700,
                        color: negroLetras,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }



  Future<void> _selectPrediction({
    required String placeId,
    required String description,
  }) async {
    if (_navigatingAfterPick) return;
    _navigatingAfterPick = true;

    if (mounted) {
      setState(() => _pickingPlace = true);
    }
    _safeSheetRepaint();

    try {
      final res = await _functions.httpsCallable('placeDetails').call({
        'placeId': placeId,
      });

      final data = Map<String, dynamic>.from(res.data);

      if (data['ok'] != true) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No pude obtener la ubicación. Intenta de nuevo.')),
          );
        }
        return;
      }

      final lat = (data['lat'] as num).toDouble();
      final lng = (data['lng'] as num).toDouble();
      final latLng = LatLng(lat, lng);

      // 🔥 NUEVO: Extraemos el nombre comercial si viene en la respuesta.
      // Si por alguna razón viene vacío, usamos la descripción larga por defecto.
      String nombreDestino = description;
      if (data.containsKey('name') && data['name'] != null && data['name'].toString().isNotEmpty) {
        nombreDestino = data['name'].toString();
      }

      final split = _splitNameAndAddress(description);
      final title = split['title']!;
      final subtitle = split['subtitle']!;

      if (!mounted) return;

      // ✅ construimos el item UNA SOLA VEZ
      final pickedItem = SearchHistoryItem(
        placeId: placeId,
        title: title,
        subtitle: subtitle,
        lat: latLng.latitude,
        lng: latLng.longitude,
      );

      // ✅ Actualiza UI + controller con el nombre comercial procesado
      setState(() {
        _textController.text = nombreDestino; // 👈 Muestra el nombre limpio en el input
        _controller.to = nombreDestino;       // 👈 Guarda el nombre limpio en el controlador para el viaje
        _controller.tolatlng = latLng;
        _predictions = [];
        _loadingPreds = false;

        // ✅ IMPORTANTE: guardamos "último destino seleccionado"
        _lastPickedPlace = pickedItem;
      });

      // ✅ Guarda historial
      await _guardarEnHistorialItem(pickedItem);

      if (!mounted) return;

      // ✅ Cierra el bottomsheet
      Navigator.of(context, rootNavigator: true).pop();

      // ✅ Navega al flujo normal
      _controller.requestDriver();
    } catch (e) {
      if (kDebugMode) print('selectPrediction error: $e');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Hubo un error cargando el destino.')),
        );
      }
    } finally {
      if (mounted) setState(() => _pickingPlace = false);
      _safeSheetRepaint();
      _navigatingAfterPick = false;
    }
  }


  Future<void> _loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final rawAny = prefs.get(_favKey);

    List<FavoritePlace> items = [];
    try {
      if (rawAny is String && rawAny.isNotEmpty) {
        final decoded = jsonDecode(rawAny) as List<dynamic>;
        items = decoded.map((e) => FavoritePlace.fromJson(Map<String, dynamic>.from(e))).toList();
      } else {
        items = [];
      }
    } catch (_) {
      await prefs.remove(_favKey);
      items = [];
    }

    if (!mounted) return;
    setState(() => favoritePlaces = items);
  }

  Future<void> _saveFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = favoritePlaces.map((e) => e.toJson()).toList();
    await prefs.setString(_favKey, jsonEncode(jsonList));
  }


  Future<void> _onDestinoChanged(String value) async {
    _debounce?.cancel();
    final q = value.trim();

    if (q.length < 3) {
      if (!mounted) return;
      setState(() {
        _predictions = [];
        _loadingPreds = false;
      });
      _safeSheetRepaint();
      return;
    }

    // muestra loader rápido
    if (mounted) {
      setState(() => _loadingPreds = true);
    }
    _safeSheetRepaint();

    _debounce = Timer(const Duration(milliseconds: 300), () async {
      try {
        final lat = _controller.currentLocation?.latitude;
        final lng = _controller.currentLocation?.longitude;

        final res = await _functions.httpsCallable('placesAutocomplete').call({
          'input': q,
          'country': 'co',
          'lat': lat,
          'lng': lng,
          'radiusMeters': 30000, // 12 km (ajústalo si quieres)
        });


        final data = Map<String, dynamic>.from(res.data);
        final list = (data['predictions'] as List? ?? []);

        final preds = list.map((e) {
          final m = Map<String, dynamic>.from(e as Map);
          return {
            'placeId': (m['placeId'] ?? '').toString(),
            'description': (m['description'] ?? '').toString(),
          };
        }).where((p) => p['placeId']!.isNotEmpty && p['description']!.isNotEmpty).toList();

        if (!mounted) return;
        setState(() => _predictions = preds);
        _safeSheetRepaint();
      } catch (_) {
        if (!mounted) return;
        setState(() => _predictions = []);
        _safeSheetRepaint();
      } finally {
        if (!mounted) return;
        setState(() => _loadingPreds = false);
        _safeSheetRepaint();
      }
    });
  }


  Widget _vistaHistorialBusquedas() {
    if (!_historyLoaded) {
      return const SizedBox.shrink();
    }

    if (searchHistory.isEmpty) {
      return _estadoSinHistorial();
    }

    return _listaHistorial();
  }


  Widget _estadoSinHistorial() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.timer_outlined,
            size: 50.r,
            color: gris,
          ),
          SizedBox(height: 10.r),
          Text(
            "Aún no tienes un\nhistorial de viajes recientes.",
            style: TextStyle(
              fontSize: 14.r,
              color: gris,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Map<String, String> _splitNameAndAddress(String description) {
    final parts = description.split(',');
    final title = parts.isNotEmpty ? parts.first.trim() : description.trim();
    final subtitle = parts.length > 1 ? parts.sublist(1).join(',').trim() : '';
    return {'title': title, 'subtitle': subtitle};
  }




  Widget _listaHistorial() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(left: 10.r, bottom: 10.r),
          child: Text(
            'Tus últimas búsquedas',
            style: TextStyle(
              fontSize: 12.r,
              fontWeight: FontWeight.w900,
              color: negroLetras,
            ),
          ),
        ),

        ...searchHistory.asMap().entries.map((entry) {
          final index = entry.key;
          final item = entry.value;

          // ✅ para pintar el ícono diferente si ya está en favoritos
          final yaEsFavorito = favoritePlaces.any((f) =>
          f.title == item.title &&
              f.subtitle == item.subtitle &&
              f.lat == item.lat &&
              f.lng == item.lng);

          return Column(
            children: [
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () async {
                    if (_tapHistorialBloqueado) return; // ✅ evita doble tap
                    _tapHistorialBloqueado = true;

                    try {
                      final hasConnection = await connectionService.hasInternetConnection();
                      if (!hasConnection) {
                        alertSinInternet();
                        return;
                      }

                      final latLng = LatLng(item.lat, item.lng);

                      setState(() {
                        _controller.to = item.subtitle.isNotEmpty
                            ? '${item.title}, ${item.subtitle}'
                            : item.title;
                        _controller.tolatlng = latLng;
                      });

                      _controller.requestDriver();
                    } finally {
                      _tapHistorialBloqueado = false; // ✅ libera
                    }
                  },

                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 1.r, horizontal: 6.r),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const Icon(Icons.location_on, size: 24, color: Colors.green),
                        const SizedBox(width: 6),

                        Expanded(
                          child: RichText(
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            text: TextSpan(
                              children: [
                                TextSpan(
                                  text: item.title,
                                  style: TextStyle(
                                    fontSize: 14.r,
                                    fontWeight: FontWeight.w900,
                                    color: negro,
                                  ),
                                ),
                                if (item.subtitle.isNotEmpty)
                                  TextSpan(
                                    text: ', ${item.subtitle}',
                                    style: TextStyle(
                                      fontSize: 12.r,
                                      fontWeight: FontWeight.w400,
                                      color: Colors.black54,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),

                        // ⭐ botón favorito (NO navega)
                        SizedBox(
                          width: 44, // ✅ área de toque estándar
                          height: 32,
                          child: InkResponse(
                            onTap: () => _guardarFavoritoDesdeHistorial(item),
                            radius: 16,
                            child: Center(
                              child: Icon(
                                yaEsFavorito ? Icons.star_rounded : Icons.star_border_rounded,
                                color: Colors.amber,
                                size: 20.r,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              if (index != searchHistory.length - 1)
                const Divider(
                  color: grisMedio,
                  height: 6,     // espacio total
                  thickness: 0.8,
                ),

            ],
          );

        }),
      ],
    );
  }

  Future<void> _guardarFavoritoDesdeHistorial(SearchHistoryItem item) async {
    final labelController = TextEditingController(text: item.title);

    final label = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Guardar en favoritos', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Colócale un nombre',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: labelController,
              decoration: InputDecoration(
                hintText: 'Ej: Casa, Oficina, Tía Julia',
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Colors.grey),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Colors.grey),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Colors.grey),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          TextButton(
            onPressed: () => Navigator.pop(context, labelController.text.trim()),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );

    if (label == null || label.isEmpty) return;

    final fav = FavoritePlace(
      label: label,
      title: item.title,
      subtitle: item.subtitle,
      lat: item.lat,
      lng: item.lng,
    );

    setState(() {
      favoritePlaces.removeWhere((f) => f.label.toLowerCase() == label.toLowerCase());
      favoritePlaces.insert(0, fav);
    });

    await _saveFavorites();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Guardado como "$label" ⭐')),
    );
  }



  Future<void> _guardarEnHistorialItem(SearchHistoryItem item) async {
    // Evitar duplicados por placeId (si viene)
    final exists = item.placeId.isNotEmpty
        ? searchHistory.any((e) => e.placeId == item.placeId)
        : searchHistory.any((e) => e.title == item.title && e.subtitle == item.subtitle);

    if (exists) return;

    setState(() {
      // Insertar primero
      searchHistory.insert(0, item);

      // Limitar a 3
      if (searchHistory.length > 3) {
        searchHistory = searchHistory.take(3).toList();
      }
    });

    await _saveSearchHistory();
  }


  void onSelectAddress(String address) async{
    // Obtener las coordenadas (LatLng) correspondientes a la dirección seleccionada
    LatLng? selectedLatLng = await getLatLngFromAddress(address);
    if (selectedLatLng != null) {
      setState(() {
        _controller.to = address;
        tolatlng = selectedLatLng;
      });
    }
  }

  Future<LatLng?> getLatLngFromAddress(String address) async {
    try {
      List<Location> locations = await locationFromAddress(address);
      if (locations.isNotEmpty) {
        return LatLng(locations.first.latitude, locations.first.longitude);
      } else {
        if (kDebugMode) {
          print("No se encontraron coordenadas para la dirección: $address");
        }
        return null;
      }
    } catch (e) {
      if (kDebugMode) {
        print("Error al obtener coordenadas para la dirección: $address, Error: $e");
      }
      return null;
    }
  }

  Future<void> _loadSearchHistory() async {
    final prefs = await SharedPreferences.getInstance();

    // 👇 leemos el valor en bruto (puede ser String o List<String>)
    final rawAny = prefs.get('search_history_v2');

    List<SearchHistoryItem> items = [];

    try {
      if (rawAny is String && rawAny.isNotEmpty) {
        final decoded = jsonDecode(rawAny) as List<dynamic>;
        items = decoded
            .map((e) => SearchHistoryItem.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      } else if (rawAny is List) {
        // 🚨 Esto es el formato viejo/incorrecto que te está rompiendo.
        // Lo borramos para que ya no vuelva a dar rojo.
        await prefs.remove('search_history_v2');
        items = [];
      } else {
        items = [];
      }
    } catch (e) {
      if (kDebugMode) print('Error cargando historial v2: $e');
      await prefs.remove('search_history_v2'); // limpia por si quedó corrupto
      items = [];
    }

    // ✅ Opcional: borra también el historial viejo para evitar mezclas
    await prefs.remove('search_history');

    if (!mounted) return;
    setState(() {
      searchHistory = items;
      _historyLoaded = true;
    });
  }


  Future<void> _saveSearchHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = searchHistory.map((e) => e.toJson()).toList();
    await prefs.setString('search_history_v2', jsonEncode(jsonList));
  }


}

class SearchHistoryItem {
  final String placeId;
  final String title;      // nombre (negrilla)
  final String subtitle;   // dirección (gris)
  final double lat;
  final double lng;

  SearchHistoryItem({
    required this.placeId,
    required this.title,
    required this.subtitle,
    required this.lat,
    required this.lng,
  });

  Map<String, dynamic> toJson() => {
    'placeId': placeId,
    'title': title,
    'subtitle': subtitle,
    'lat': lat,
    'lng': lng,
  };

  factory SearchHistoryItem.fromJson(Map<String, dynamic> json) {
    return SearchHistoryItem(
      placeId: (json['placeId'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      subtitle: (json['subtitle'] ?? '').toString(),
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
    );
  }
}

class FavoritePlace {
  final String label;     // Casa / Oficina / Tía Julia
  final String title;     // nombre en negrilla
  final String subtitle;  // dirección
  final double lat;
  final double lng;

  FavoritePlace({
    required this.label,
    required this.title,
    required this.subtitle,
    required this.lat,
    required this.lng,
  });

  Map<String, dynamic> toJson() => {
    'label': label,
    'title': title,
    'subtitle': subtitle,
    'lat': lat,
    'lng': lng,
  };

  factory FavoritePlace.fromJson(Map<String, dynamic> json) {
    return FavoritePlace(
      label: (json['label'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      subtitle: (json['subtitle'] ?? '').toString(),
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
    );
  }
}

class OrigenSearchField extends StatefulWidget {
  final Function(String) onChanged;
  const OrigenSearchField({super.key, required this.onChanged});

  @override
  State<OrigenSearchField> createState() => _OrigenSearchFieldState();
}

class _OrigenSearchFieldState extends State<OrigenSearchField> {
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    // El dispose aquí es seguro porque pertenece a este widget
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      autofocus: true,
      controller: _controller,
      textCapitalization: TextCapitalization.sentences,
      cursorColor: Colors.black,
      onChanged: widget.onChanged,
      decoration: InputDecoration(
        hintText: 'Escribe tu lugar de recogida…',
        hintStyle: TextStyle(fontSize: 13.r),
        prefixIcon: const Icon(Icons.my_location, color: Colors.green),
        border: InputBorder.none,
      ),
    );
  }
}
class OrigenTextField extends StatefulWidget {
  final Function(String) onChanged;
  const OrigenTextField({super.key, required this.onChanged});

  @override
  State<OrigenTextField> createState() => _OrigenTextFieldState();
}

class _OrigenTextFieldState extends State<OrigenTextField> {
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      autofocus: true,
      controller: _controller,
      textCapitalization: TextCapitalization.sentences,
      cursorColor: Colors.black,
      onChanged: widget.onChanged,
      decoration: InputDecoration(
        hintText: 'Escribe tu lugar de recogida…',
        prefixIcon: const Icon(Icons.my_location, color: Colors.green),
        border: InputBorder.none,
      ),
    );
  }
}


