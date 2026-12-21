import 'dart:async';

import 'package:apptaxis/Pages/travel_info_page/travel_info_Controller/travel_info_Controller.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../helpers/FormValidators.dart';
import '../../helpers/conectivity_service.dart';
import '../../helpers/header_text.dart';
import '../../models/promocion.dart';
import '../../src/colors/colors.dart';
import 'package:cloud_firestore/cloud_firestore.dart';


class ClientTravelInfoPage extends StatefulWidget {
  const ClientTravelInfoPage({super.key});

  @override
  State<ClientTravelInfoPage> createState() => _ClientTravelInfoPageState();
}

class _ClientTravelInfoPageState
    extends State<ClientTravelInfoPage>

    with TickerProviderStateMixin {

  final TravelInfoController _controller = Get.put(TravelInfoController());
  late bool isVisibleTarjetaSolicitandoConductor = false;
  late String formattedTarifa;
  late String formattedTarifaFinal;
  int? tarifa;
  bool _isSearching = false;
  GlobalKey<ScaffoldState> key = GlobalKey<ScaffoldState>();
  late bool isVisibleCajonApuntesAlConductor = false;
  final TextEditingController _con = TextEditingController();
  String? apuntesAlConductor;
  String? tipoServicioSeleccionado;
  final ConnectionService connectionService = ConnectionService();
  bool _loadingRoute = true;

  String _metodoPagoSeleccionado = 'Efectivo';

  String _caracteristicaSeleccionada = 'No';
  late AnimationController _waveController;

  final List<String> _caracteristicasVehiculo = [
    'No', // 👈 default
    'Aire acondicionado',
    'Vidrios polarizados',
    'Con baúl',
    'Silla de ruedas',
    'Con mascota',
  ];

  String _tipoServicioSeleccionado = 'standard'; // 'standard' | 'vip'

  int _valorVipExtra = 0;
  int _valorYellowWomanExtra = 0;

  bool _vipHabilitado = false;
  bool _yellowWomanHabilitado = false;
  bool _cargandoValorVip = false;

  Timer? _timerBusqueda;

  int _reintentosBusqueda = 0;
  String _mensajeBusqueda = "Buscando conductores cercanos...";
  int _conductoresConsultados = 0;

  Promocion? promocionAplicada;

  int descuentoPromocion = 0;

  int tarifaFinalConDescuento = 0;


  bool buscandoConductor = false;
  bool _isCanceling = false;


  @override
  void initState() {
    super.initState();

    /// 🔥 WAVES
    _waveController = AnimationController(

      vsync: this,

      duration: const Duration(
        milliseconds: 4200,
      ),
    )..repeat();

    _loadingRoute = true;

    SchedulerBinding.instance
        .addPostFrameCallback((_) async {

      await connectionService
          .checkConnectionAndShowCard(

        context,

            () async {

          if (mounted) {
            setState(() {
              _loadingRoute = true;
            });
          }

          await _controller.init(
            context,
            refresh,
          );

          _controller.conductoresEncontradosCallback = (cantidad) {
            if (!mounted) return;

            // 🔥 NUEVO: Si el controlador envía -1, apagamos las ondas y la búsqueda de inmediato
            if (cantidad == -1) {
              setState(() {
                _conductoresConsultados = 0;
                isVisibleTarjetaSolicitandoConductor = false;
                _isSearching = false;
              });
              return; // Rompe la ejecución para que no asigne el -1 a la variable visual
            }

            // Si llega un número normal (0, 1, 2...), actualiza el contador en pantalla
            setState(() {
              _conductoresConsultados = cantidad;
            });
          };

          final args =
          ModalRoute.of(context)
              ?.settings
              .arguments

          as Map<String, dynamic>?;

          if (args != null) {

            final promoMap =
            args['promocion_aplicada'];

            if (promoMap != null) {

              promocionAplicada =
                  Promocion.fromJson(

                    promoMap['id'],

                    promoMap,
                  );

              descuentoPromocion =
                  promocionAplicada!
                      .bono;
            }
          }

          /// ✅ CARGAR VIP
          await _cargarValorVip();

          if (mounted) {

            setState(() {

              _loadingRoute = false;
            });
          }
        },
      );
    });
  }

  Future<void> _cargarValorVip() async {
    if (_cargandoValorVip) return;

    try {
      _cargandoValorVip = true;

      final snap = await FirebaseFirestore.instance
          .collection('Prices')
          .doc('info')
          .get();

      final data = snap.data();

      final vip = int.tryParse(
        data?['valor_vip']?.toString() ?? '',
      ) ?? 0;

      final yellowWoman = int.tryParse(
        data?['valor_yellow_woman']?.toString() ?? '',
      ) ?? 0;

      if (mounted) {
        setState(() {
          _valorVipExtra = vip > 0 ? vip : 0;
          _valorYellowWomanExtra =
          yellowWoman > 0 ? yellowWoman : 0;

          _vipHabilitado = data?['vip_habilitado'] == true && _valorVipExtra > 0;

          _yellowWomanHabilitado = data?['yellow_woman_habilitado'] == true && _valorYellowWomanExtra > 0;

          if ((_tipoServicioSeleccionado == 'vip' &&
              !_vipHabilitado) ||
              (_tipoServicioSeleccionado == 'yellowwoman' &&
                  !_yellowWomanHabilitado)) {
            _tipoServicioSeleccionado = 'standard';
          }
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _valorVipExtra = 0;
          _valorYellowWomanExtra = 0;

          _vipHabilitado = false;
          _yellowWomanHabilitado = false;

          _tipoServicioSeleccionado = 'standard';
        });
      }
    } finally {
      _cargandoValorVip = false;
    }
  }

  @override
  void dispose() {
    _timerBusqueda?.cancel();
    _controller.dispose();
    _waveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context, designSize: const Size(375, 812));
    final base =

    _controller.total == null

        ? null

        : _controller.total!.toInt();
    final esVip = _tipoServicioSeleccionado == 'vip';
    final esYellowWoman = _tipoServicioSeleccionado == 'yellowwoman';

    _controller.recargoYellowWoman =
    esYellowWoman ? _valorYellowWomanExtra.toDouble() : 0.0;

    tarifa = base == null
        ? null
        : base +
        (esVip ? _valorVipExtra : 0) +
        _controller.recargoYellowWoman.toInt();

    if (tarifa == null) {

      tarifaFinalConDescuento = 0;

    } else {

      tarifaFinalConDescuento =
          tarifa! - descuentoPromocion;

      if (tarifaFinalConDescuento < 0) {

        tarifaFinalConDescuento = 0;
      }
    }
    formattedTarifa =

    tarifa == null

        ? ''

        : FormatUtils.formatCurrency(
      tarifa!,
    );

    formattedTarifaFinal =

    tarifa == null

        ? ''

        : FormatUtils.formatCurrency(
      tarifaFinalConDescuento,
    );
    String from = _controller.from;
    String to = _controller.to;
    return WillPopScope(
      onWillPop: () async {
        await _controller.deleteTravelInfo();
        return true;
      },
      child: Scaffold(
        backgroundColor: grisMapa,
        key: _controller.key,
        body: Stack(

          children: [

            Column(
              children: [

                /// 🔥 MAPA DINÁMICO
                Expanded(
                  flex: descuentoPromocion > 0 ? 3 : 4,

                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _googleMapsWidget(),
                      _tarjetaSolicitandoConductor(),
                    ],
                  ),
                ),

                /// 🔥 CAJÓN DINÁMICO
                SafeArea(
                  top: false,

                  child: AnimatedContainer(

                    duration:
                    const Duration(milliseconds: 350),

                    curve: Curves.easeInOut,

                    child: isVisibleTarjetaSolicitandoConductor

                        ? _cardSolicitudMinimizada()

                        : _cardInfoViaje(
                      from,
                      to,
                    ),
                  ),
                 ),

              ],
            ),

            /// 🔙 BOTÓN
            Align(
              alignment: Alignment.topLeft,
              child: _buttonVolverAtras(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _cardSolicitudMinimizada() {

    return Container(

      width: double.infinity,

      padding: EdgeInsets.only(
        top: 16.r,
        left: 20.r,
        right: 20.r,
        bottom:
        MediaQuery.of(context)
            .padding
            .bottom + 15.r,
      ),

      decoration: BoxDecoration(

        color: Colors.white,

        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(28.r),
          topRight: Radius.circular(28.r),
        ),

        boxShadow: [

          BoxShadow(
            color: Colors.black.withOpacity(0.10),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),

      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [

          /// 🔥 HANDLE
          Container(
            width: 45.r,
            height: 5.r,

            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius:
              BorderRadius.circular(20.r),
            ),
          ),

          SizedBox(height: 18.r),

          /// ENCABEZADO DE BÚSQUEDA
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 8.r,
                    height: 8.r,
                    decoration: const BoxDecoration(
                      color: Color(0xFFF5C518),
                      shape: BoxShape.circle,
                    ),
                  ),
                  SizedBox(width: 8.r),
                  Text(
                    'SOLICITUD EN CURSO',
                    style: TextStyle(
                      fontSize: 10.r,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                      color: Colors.black54,
                    ),
                  ),
                ],
              ),

              SizedBox(height: 10.r),

              Text(
                'Buscando tu taxi…',
                style: TextStyle(
                  fontSize: 24.r,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.7,
                  color: negro,
                ),
              ),

              SizedBox(height: 5.r),

              Text(
                _controller.mensajeTarjeta,
                style: TextStyle(
                  fontSize: 12.r,
                  fontWeight: FontWeight.w500,
                  color: Colors.black54,
                ),
              ),

              SizedBox(height: 14.r),

              ClipRRect(
                borderRadius: BorderRadius.circular(8.r),
                child: LinearProgressIndicator(
                  minHeight: 5.r,
                  backgroundColor: const Color(0xFFFFF4CB),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    Color(0xFFF5C518),
                  ),
                ),
              ),

              if (_conductoresConsultados > 0) ...[
                SizedBox(height: 12.r),

                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.r,
                    vertical: 7.r,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF8DE),
                    borderRadius: BorderRadius.circular(9.r),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6.r,
                        height: 6.r,
                        decoration: const BoxDecoration(
                          color: Color(0xFFD5A600),
                          shape: BoxShape.circle,
                        ),
                      ),
                      SizedBox(width: 7.r),
                      Text(
                        '$_conductoresConsultados '
                            '${_conductoresConsultados == 1 ? 'taxi cercano' : 'taxis cercanos'}',
                        style: TextStyle(
                          fontSize: 11.r,
                          fontWeight: FontWeight.w700,
                          color: negro,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),

          SizedBox(height: 12.r),

          const Divider(
            color: Color(0xFFEEEEEE),
            thickness: 1,
            height: 1,
          ),

          SizedBox(height: 12.r),

          /// DESTINO
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.only(top: 3.r),
                child: Icon(
                  Icons.location_on_rounded,
                  color: const Color(0xFFEFBC19),
                  size: 21.r,
                ),
              ),

              SizedBox(width: 10.r),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'DESTINO',
                      style: TextStyle(
                        fontSize: 10.r,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                        color: Colors.black45,
                      ),
                    ),

                    SizedBox(height: 4.r),

                    Text(
                      _controller.to ?? '',
                      softWrap: true,
                      style: TextStyle(
                        fontSize: 13.r,
                        fontWeight: FontWeight.w700,
                        height: 1.4,
                        color: negro,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          SizedBox(height: 14.r),

          /// TARIFA
          Container(

            padding: EdgeInsets.symmetric(
              horizontal: 14.r,
              vertical: 10.r,
            ),

            decoration: BoxDecoration(

              color: descuentoPromocion > 0
                  ? const Color(0xFFF0F8F2)
                  : const Color(0xFFF4F5F7),

              borderRadius:
              BorderRadius.circular(16.r),
            ),

            child: Row(

              mainAxisAlignment:
              MainAxisAlignment.spaceBetween,

              children: [

                Text(
                  descuentoPromocion > 0
                      ? 'TOTAL PROMO'
                      : 'TOTAL DEL VIAJE',

                  style: TextStyle(
                    fontSize: 12.r,
                    fontWeight: FontWeight.w800,
                    color:
                    descuentoPromocion > 0
                        ? Colors.green
                        : Colors.black54,
                  ),
                ),

                Text(

                  tarifa == null

                      ? 'Calculando...'

                      : tarifaFinalConDescuento <= 0 &&
                      descuentoPromocion > 0

                      ? 'Gratis 🎉'

                      : formattedTarifaFinal,

                  style: TextStyle(

                    fontSize:

                    tarifa == null

                        ? 16.r

                        : tarifaFinalConDescuento <= 0 &&
                        descuentoPromocion > 0

                        ? 16.r

                        : 18.r,

                    fontWeight: FontWeight.w900,

                    color:
                    descuentoPromocion > 0
                        ? Colors.green
                        : negro,
                  ),
                )
              ],
            ),
          ),

          SizedBox(height: 16.r),

          /// CANCELAR
          SizedBox(
            width: double.infinity,
            height: 48.r,
            child: ElevatedButton.icon(
              onPressed: () async {
                if (_isCanceling) return; // Evita clics dobles
                setState(() => _isCanceling = true);
                await cancelarSolicitudConSeguridad();
                if (mounted) setState(() => _isCanceling = false);
              },
              icon: Icon(Icons.close, size: 18.r),
              label: Text(
                'Cancelar solicitud',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.r),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: negro,
                elevation: 0,
                side: const BorderSide(
                  color: Color(0xFFDADDE1),
                  width: 1,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16.r),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void refresh(){
    if(mounted){
      setState(() {
      });
    }
  }

  Future<void> cancelarSolicitudConSeguridad() async {
    // 1. Confirmación visual
    final confirm = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: const Text("Cancelar solicitud"),
        content: const Text("¿Estás seguro de que quieres cancelar el servicio?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("No")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Sí, cancelar"),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    // 2. Verificación de Red
    final hasInternet = await connectionService.hasInternetConnection();
    if (!hasInternet) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text("Sin conexión"),
            content: const Text("No podemos verificar el estado del servicio. Es posible que ya haya sido aceptado."),
            actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text("Entendido"))],
          ),
        );
      }
      return;
    }

    // 3. Verificación en Firebase
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final doc = await FirebaseFirestore.instance.collection('TravelInfo').doc(uid).get();

    // Si ya fue aceptado, ignoramos la cancelación y redirigimos
    if (doc.exists &&
        doc.get('status') != 'created' &&
        doc.get('status') != 'no_driver_found') {
      if (mounted) {
        Navigator.pushNamedAndRemoveUntil(context, 'travel_map_page', (route) => false, arguments: uid);
      }
      return;
    }

    // 4. Si sigue en 'created', cancelamos
    final solicitudEliminada = await _controller.deleteTravelInfo();

    if (!mounted) return;

    if (!solicitudEliminada) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No pudimos cancelar la solicitud.'),
        ),
      );
      return;
    }

    _timerBusqueda?.cancel();
    _controller.detenerBusquedaLogica();

    Navigator.pop(context);
  }

  void _mostrarDetalleTarifa() {

    if (tarifa == null) return;

    final recargoVip =
    _tipoServicioSeleccionado == 'vip' ? _valorVipExtra : 0;

    final tarifaBase = tarifa!
        - _controller.recargoNocturno.toInt()
        - _controller.recargoDominical.toInt()
        - _controller.recargoAeropuerto.toInt()
        - _controller.recargoYellowWoman.toInt()
        - recargoVip;

    showModalBottomSheet(

      context: context,

      backgroundColor: Colors.transparent,

      builder: (_) {

        return Container(

          padding: EdgeInsets.all(20.r),

          decoration: BoxDecoration(

            color: Colors.white,

            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(28.r),
              topRight: Radius.circular(28.r),
            ),
          ),

          child: Column(

            mainAxisSize: MainAxisSize.min,

            children: [

              Container(
                width: 45.r,
                height: 5.r,

                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius:
                  BorderRadius.circular(20.r),
                ),
              ),

              SizedBox(height: 18.r),

              Text(

                'Detalle de la tarifa',

                style: TextStyle(
                  fontSize: 18.r,
                  fontWeight: FontWeight.w900,
                  color: negro,
                ),
              ),

              SizedBox(height: 20.r),

              _itemTarifa(
                'Tarifa base',
                tarifaBase,
              ),

              if (_controller.recargoNocturno > 0)

                _itemTarifa(
                  '🌙 Recargo nocturno',
                  _controller.recargoNocturno.toInt(),
                ),

              if (_controller.recargoDominical > 0)

                _itemTarifa(
                  '📅 Dominical/Festivo',
                  _controller.recargoDominical.toInt(),
                ),

              if (_controller.recargoAeropuerto > 0)

                _itemTarifa(
                  '✈️ Aeropuerto',
                  _controller.recargoAeropuerto.toInt(),
                ),

              if (recargoVip > 0)
                _itemTarifa(
                  '👑 Recargo VIP',
                  recargoVip,
                ),

              if (_controller.recargoYellowWoman > 0)
                _itemTarifa(
                  '💛 Yellow Woman',
                  _controller.recargoYellowWoman.toInt(),
                ),

              if (descuentoPromocion > 0)

                _itemTarifa(
                  '🎁 Bono MetaX',
                  -descuentoPromocion,
                  esDescuento: true,
                ),

              Divider(height: 28.r),

              Row(

                mainAxisAlignment:
                MainAxisAlignment.spaceBetween,

                children: [

                  Text(

                    'TOTAL',

                    style: TextStyle(
                      fontSize: 16.r,
                      fontWeight: FontWeight.w900,
                    ),
                  ),

                  Text(

                    formattedTarifaFinal,

                    style: TextStyle(
                      fontSize: 18.r,
                      fontWeight: FontWeight.w900,
                      color: primary,
                    ),
                  ),
                ],
              ),

              SizedBox(
                height: MediaQuery.of(context)
                    .padding
                    .bottom,
              ),
            ],
          ),
        );
      },
    );
  }


  Widget _itemTarifa(
      String titulo,
      int valor, {
        bool esDescuento = false,
      }) {

    return Padding(

      padding: EdgeInsets.only(bottom: 12.r),

      child: Row(

        mainAxisAlignment:
        MainAxisAlignment.spaceBetween,

        children: [

          Text(

            titulo,

            style: TextStyle(
              fontSize: 14.r,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),

          Text(

            esDescuento
                ? '- ${FormatUtils.formatCurrency(valor.abs())}'
                : '+ ${FormatUtils.formatCurrency(valor)}',

            style: TextStyle(

              fontSize: 14.r,

              fontWeight: FontWeight.w800,

              color:
              esDescuento
                  ? Colors.green
                  : Colors.black,
            ),
          ),
        ],
      ),
    );
  }

  Widget _googleMapsWidget() {
    return GoogleMap(
        mapType: MapType.normal,
        initialCameraPosition: _controller.initialPosition,
        onMapCreated: _controller.onMapCreated,
        rotateGesturesEnabled: false,
        zoomControlsEnabled: false,
        tiltGesturesEnabled: false,
      markers:

      isVisibleTarjetaSolicitandoConductor

          ?

      Set<Marker>.of(

        _controller.markers.values.where(

              (marker) =>

          marker.markerId.value !=
              'to',
        ),
      )

          :

      Set<Marker>.of(
        _controller.markers.values,
      ),
      polylines:

      isVisibleTarjetaSolicitandoConductor

          ? {}

          : _loadingRoute

          ? {}

          : _controller.polylines,
      );
  }


  Widget _buttonVolverAtras(){
    return SafeArea(
      child: GestureDetector(
        onTap: (){
          Navigator.of(context).pop(); // Agrega esta línea para manejar el evento de retroceso
        },
        child: Container(
          margin: EdgeInsets.only(right: 10.r,  left: 10.r),
          child: Card(
            shape: const CircleBorder(),
            surfaceTintColor: Colors.white,
            color: Colors.white,
            elevation: 2,
            child: Container(
                padding: EdgeInsets.all(5.r),
                child: Icon(Icons.arrow_back, color: negroLetras, size:25.r,)),

          ),
        ),
      ),
    );
  }

  Widget _cardInfoViaje(String from, String to){
    return Container(
      width: double.infinity,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.75,
      ),
      decoration: BoxDecoration(
        color: blanco,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(28.r),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.10),
            offset: const Offset(0, -4),
            blurRadius: 24.r,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(height: 10.r),
          Container(
            width: 36.r,
            height: 4.r,
            decoration: BoxDecoration(
              color: grisMedio,
              borderRadius: BorderRadius.circular(10.r),
            ),
          ),
      SizedBox(height: 14.r),

      Flexible(
      child: SingleChildScrollView(
      keyboardDismissBehavior:
      ScrollViewKeyboardDismissBehavior.onDrag,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [

          /// RESUMEN DEL RECORRIDO
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 20.r),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tu recorrido',
                  style: TextStyle(
                    fontSize: 19.r,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    color: negro,
                  ),
                ),
                SizedBox(height: 14.r),
                Row(
                  children: [
                    Column(
                      children: [
                        Icon(
                          Icons.radio_button_checked_rounded,
                          size: 19.r,
                          color: negro,
                        ),
                        Container(
                          width: 1.5.r,
                          height: 32.r,
                          color: grisMedio,
                        ),
                        Icon(
                          Icons.location_on_rounded,
                          size: 24.r,
                          color: primary,
                        ),
                      ],
                    ),
                    SizedBox(width: 12.r),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Lugar de recogida',
                            style: TextStyle(
                              fontSize: 10.r,
                              color: gris,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          SizedBox(height: 3.r),
                          Text(
                            from,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.r,
                              fontWeight: FontWeight.w600,
                              color: negro,
                            ),
                          ),
                          Divider(
                            height: 18.r,
                            color: grisClaro,
                          ),
                          Text(
                            'Destino',
                            style: TextStyle(
                              fontSize: 10.r,
                              color: gris,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          SizedBox(height: 3.r),
                          Text(
                            to,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15.r,
                              fontWeight: FontWeight.w800,
                              color: negro,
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

          const SizedBox(height: 5),

          /// DISTANCIA, DURACIÓN Y DETALLES
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: 20.r,
              vertical: 8.r,
            ),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: 10.r,
                vertical: 8.r,
              ),
              decoration: BoxDecoration(
                color: grisClaro.withOpacity(0.45),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.route_rounded,
                              size: 14.r,
                              color: gris,
                            ),
                            SizedBox(width: 4.r),
                            Text(
                              'Distancia',
                              style: TextStyle(
                                fontSize: 10.r,
                                color: gris,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 3.r),
                        Text(
                          _controller.km ?? '',
                          style: TextStyle(
                            fontSize: 14.r,
                            fontWeight: FontWeight.w800,
                            color: negro,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 30.r,
                    color: grisMedio,
                  ),
                  SizedBox(width: 10.r),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.schedule_rounded,
                              size: 14.r,
                              color: gris,
                            ),
                            SizedBox(width: 4.r),
                            Text(
                              'Duración',
                              style: TextStyle(
                                fontSize: 10.r,
                                color: gris,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 3.r),
                        Text(
                          _controller.min ?? '',
                          style: TextStyle(
                            fontSize: 14.r,
                            fontWeight: FontWeight.w800,
                            color: negro,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 30.r,
                    color: grisMedio,
                  ),
                  SizedBox(width: 8.r),
                  InkWell(
                    borderRadius: BorderRadius.circular(8.r),
                    onTap: tarifa == null
                        ? null
                        : _mostrarDetalleTarifa,
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 4.r,
                        vertical: 12.r,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.receipt_long_rounded,
                            size: 16.r,
                            color: negroLetras,
                          ),
                          SizedBox(width: 4.r),
                          Text(
                            'Detalles de tarifa',
                            style: TextStyle(
                              fontSize: 11.r,
                              fontWeight: FontWeight.w700,
                              color: negroLetras,
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 16.r,
                            color: negroLetras,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 8.r),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 20.r),
            child: _selectorTipoServicio(),
          ),

          SizedBox(height: 20.r),

          /// MÉTODOS DE PAGO
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 12.r),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '¿Cómo quieres pagar?',
                  style: TextStyle(
                    fontSize: 12.r,
                    fontWeight: FontWeight.w800,
                    color: negro,
                  ),
                ),
                SizedBox(height: 6.r),
                _metodoPagoSelector(),
              ],
            ),
          ),

          const SizedBox(height: 15),

          Padding(
            padding: EdgeInsets.symmetric(horizontal: 12.r),
            child: _textApuntes(),
          ),

          SizedBox(height: 12.r),
        ],
      ),
      ),
      ),

          const Divider(
            height: 1,
            color: grisClaro,
          ),

          SizedBox(height: 12.r),

          /// BOTÓN
          Container(
            width: double.infinity,
            height: 50.r,
            margin: EdgeInsets.only(
              left: 20.r,
              right: 20.r,
              bottom: 12.r,
            ),
            child: ElevatedButton(
              onPressed: (_controller.isCalculatingTrip || !_controller.canConfirmTrip)
                  ? null
                  : () async {
                FocusScope.of(context).unfocus();

                await connectionService.checkConnectionAndShowCard(
                  context,
                      () {
                    verificarCedulaInicial();
                  },
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: 2,
                padding: EdgeInsets.symmetric(vertical: 10.r),
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 150),
                child: _controller.isCalculatingTrip
                    ? Row(
                  key: const ValueKey('loading'),
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 14.r,
                      height: 14.r,
                      child: const CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.black),
                      ),
                    ),
                    SizedBox(width: 8.r),
                    Text(
                      'Calculando ruta...',
                      style: TextStyle(
                        color: Colors.black,
                        fontSize: 14.r,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                )
                    : Row(
                  key: const ValueKey('idle'),
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'SOLICITAR SERVICIO',
                      style: TextStyle(
                        color: Colors.black,
                        fontSize: 16.r,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _resumenPromocion() {

    return Container(

      margin: EdgeInsets.symmetric(
        horizontal: 17.r,
        vertical: 6.r,
      ),

      padding: EdgeInsets.all(12.r),

      decoration: BoxDecoration(

        color: Colors.green.withOpacity(0.06),

        borderRadius: BorderRadius.circular(18.r),

        border: Border.all(
          color: Colors.green.withOpacity(0.25),
        ),
      ),

      child: Column(
        children: [

          /// SUBTOTAL
          Row(
            mainAxisAlignment:
            MainAxisAlignment.spaceBetween,

            children: [

              Text(
                'Tarifa estimada',

                style: TextStyle(
                  fontSize: 13.r,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),

              Text(
                formattedTarifa,

                style: TextStyle(
                  fontSize: 13.r,
                  fontWeight: FontWeight.w700,
                  color: Colors.black87,
                ),
              ),
            ],
          ),

          SizedBox(height: 8.r),

          /// BONO
          Row(
            mainAxisAlignment:
            MainAxisAlignment.spaceBetween,

            children: [

              Row(
                children: [

                  Icon(
                    Icons.local_offer,
                    color: Colors.green,
                    size: 16.r,
                  ),

                  SizedBox(width: 5.r),

                  Text(
                    'Bono MetaX',

                    style: TextStyle(
                      fontSize: 13.r,
                      fontWeight: FontWeight.w700,
                      color: Colors.green,
                    ),
                  ),
                ],
              ),

              Text(
                '- ${FormatUtils.formatCurrency(descuentoPromocion)}',

                style: TextStyle(
                  fontSize: 14.r,
                  fontWeight: FontWeight.w900,
                  color: Colors.green,
                ),
              ),
            ],
          ),

          SizedBox(height: 12.r),

          Divider(
            color: Colors.green.withOpacity(0.2),
            height: 1,
          ),

          SizedBox(height: 12.r),

          /// TOTAL FINAL
          Row(
            mainAxisAlignment:
            MainAxisAlignment.spaceBetween,

            children: [

              Text(
                'Total a pagar',

                style: TextStyle(
                  fontSize: 15.r,
                  fontWeight: FontWeight.w900,
                  color: Colors.black,
                ),
              ),

              Text(

                tarifa == null

                    ? 'Calculando...'

                    : tarifaFinalConDescuento <= 0 &&
                    descuentoPromocion > 0

                    ? 'Gratis 🎉'

                    : formattedTarifaFinal,

                style: TextStyle(

                  fontSize: tarifaFinalConDescuento <= 0
                      ? 15.r
                      : 17.r,

                  fontWeight: FontWeight.w900,

                  color: Colors.green,
                ),
              )
            ],
          ),
        ],
      ),
    );
  }

  Widget _selectorTipoServicio() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Elige cómo viajar',
          style: TextStyle(
            fontSize: 20.r,
            fontWeight: FontWeight.w800,
            color: negro,
            letterSpacing: -0.5,
          ),
        ),
        SizedBox(height: 4.r),
        Text(
          'Un servicio para cada momento.',
          style: TextStyle(
            fontSize: 12.r,
            color: gris,
            fontWeight: FontWeight.w500,
          ),
        ),
        SizedBox(height: 14.r),
        _buildTipoServicioItem(
          id: 'standard',
          titulo: 'Standard',
          descripcion: 'Práctico y económico',
          imagen: 'assets/taxi_standard.png',
        ),
        if (_vipHabilitado) ...[
          SizedBox(height: 6.r),
          _buildTipoServicioItem(
            id: 'vip',
            titulo: 'VIP',
            descripcion: 'Mayor comodidad',
            imagen: 'assets/taxi_vip.png',
          ),
        ],
        if (_yellowWomanHabilitado) ...[
          SizedBox(height: 6.r),
          _buildTipoServicioItem(
            id: 'yellowwoman',
            titulo: 'Yellow Woman',
            descripcion: 'Mujer conductora',
            imagen: 'assets/taxi_yellow_woman.png',
          ),
        ],
      ],
    );
  }

  Widget _buildTipoServicioItem({
    required String id,
    required String titulo,
    required String descripcion,
    required String imagen,
  }) {
    final seleccionado = _tipoServicioSeleccionado == id;

    final base = _controller.total?.toInt();

    final recargo = id == 'vip'
        ? _valorVipExtra
        : id == 'yellowwoman'
        ? _valorYellowWomanExtra
        : 0;

    final disponible = id == 'standard' || recargo > 0;

    final tieneBono =
        disponible && base != null && descuentoPromocion > 0;

    final precioOriginal = base == null
        ? null
        : base + recargo;

    final precioFinal = base == null
        ? null
        : (base + recargo - descuentoPromocion)
        .clamp(0, base + recargo)
        .toInt();

    final textoPrecio = !disponible
        ? 'No disponible'
        : precioFinal == null
        ? 'Calculando...'
        : precioFinal == 0 && descuentoPromocion > 0
        ? 'Gratis'
        : FormatUtils.formatCurrency(precioFinal);

    return Semantics(
      button: true,
      selected: seleccionado,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12.r),
          onTap: () {
            if (!mounted) return;

            if (id == 'vip' && _valorVipExtra <= 0) return;

            if (id == 'yellowwoman' && _valorYellowWomanExtra <= 0) return;

            setState(() {
              _tipoServicioSeleccionado = id;
            });
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            width: double.infinity,
            padding: EdgeInsets.symmetric(
              horizontal: 10.r,
              vertical: 8.r,
            ),
            decoration: BoxDecoration(
              color: seleccionado
                  ? primary.withOpacity(0.10)
                  : blanco,
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(
                color: seleccionado ? primary : grisClaro,
                width: seleccionado ? 1.8 : 1.0,
              ),
            ),
            child: Row(
              children: [
                Image.asset(
                  imagen,
                  width: 76.r,
                  height: 40.r,
                  fit: BoxFit.contain,
                ),
                SizedBox(width: 8.r),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        titulo,
                        style: TextStyle(
                          fontSize: 14.r,
                          fontWeight: FontWeight.w800,
                          color: negro,
                        ),
                      ),
                      SizedBox(height: 2.r),
                      Text(
                        descripcion,
                        style: TextStyle(
                          fontSize: 11.r,
                          fontWeight: FontWeight.w500,
                          color: negroLetras,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 6.r),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (tieneBono) ...[
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.card_giftcard_rounded,
                            size: 12.r,
                            color: Colors.green.shade700,
                          ),
                          SizedBox(width: 3.r),
                          Text(
                            '-${FormatUtils.formatCurrency(descuentoPromocion)}',
                            style: TextStyle(
                              fontSize: 9.r,
                              fontWeight: FontWeight.w700,
                              color: Colors.green.shade700,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 2.r),
                      Text(
                        FormatUtils.formatCurrency(precioOriginal!),
                        style: TextStyle(
                          fontSize: 10.r,
                          fontWeight: FontWeight.w500,
                          color: gris,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                      SizedBox(height: 1.r),
                    ],
                    Text(
                      textoPrecio,
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontSize: precioFinal == null || !disponible
                            ? 10.r
                            : 14.r,
                        fontWeight: FontWeight.w800,
                        color: !disponible
                            ? gris
                            : tieneBono
                            ? Colors.green.shade700
                            : negro,
                      ),
                    ),
                  ],
                ),
                SizedBox(width: 6.r),
                Icon(
                  seleccionado
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: seleccionado ? primary : grisMedio,
                  size: 18.r,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _metodoPagoSelector() {
    return Row(
      children: [
        _buildMetodoPagoItem('Efectivo'),
        SizedBox(width: 8.r),
        _buildMetodoPagoItem('Nequi'),
        SizedBox(width: 8.r),
        _buildMetodoPagoItem('Daviplata'),
      ],
    );
  }

  Widget _buildMetodoPagoItem(String metodo) {
    final bool seleccionado = _metodoPagoSeleccionado == metodo;
    const Color verde = Colors.green;

    return GestureDetector(
      onTap: () {
        setState(() {
          _metodoPagoSeleccionado = metodo;
        });
      },
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 10.r, vertical: 6.r),
        decoration: BoxDecoration(
          color: seleccionado ? verde.withOpacity(0.1) : Colors.white,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(
            color: seleccionado ? verde : Colors.grey.shade300,
            width: 1.3,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 14.r,
              height: 14.r,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: seleccionado ? verde : Colors.grey,
                  width: 2,
                ),
              ),
              child: seleccionado
                  ? Center(
                child: Container(
                  width: 6.r,
                  height: 6.r,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: verde,
                  ),
                ),
              )
                  : null,
            ),
            SizedBox(width: 6.r),
            Text(
              metodo,
              style: TextStyle(
                fontSize: 12.r,
                fontWeight: FontWeight.w700,
                color: negro,
              ),
            ),
          ],
        ),
      ),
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

  Widget _textApuntes() {
    return Column(
        crossAxisAlignment: CrossAxisAlignment.start, // ✅ TODO a la izquierda
        children: [
          Text(
            '¿Requieres algo especial para este viaje?',
            style: TextStyle(
              fontSize: 12.r,
              fontWeight: FontWeight.w800,
              color: negro,
            ),
          ),
          SizedBox(height: 6.r),

          // 🔥 Contenedor ancho completo
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: 12.r),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(color: grisMedio, width: 1.3),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _caracteristicaSeleccionada,
                isExpanded: true, // ✅ CLAVE para que ocupe todo el ancho
                icon: Icon(
                  Icons.keyboard_arrow_down,
                  color: grisMedio,
                  size: 22.r,
                ),
                items: _caracteristicasVehiculo.map((c) {
                  return DropdownMenuItem<String>(
                    value: c,
                    child: Text(
                      c,
                      textAlign: TextAlign.left, // ✅ texto a la izquierda
                      style: TextStyle(
                        fontSize: 13.r,
                        fontWeight: FontWeight.w700,
                        color: negro,
                      ),
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value == null) return;
                  setState(() => _caracteristicaSeleccionada = value);
                },
              ),
            ),
          ),
        ],
      );
  }


  void verificarCedulaInicial() async {

    _startSearch();

    /// 🔥 1. VALIDAR SI HAY CONDUCTORES ANTES DE TODO
    bool hayConductores =
    await _controller.hayConductoresEnRadio();

    if (!hayConductores) {

      if (mounted) {

        setState(() {

          isVisibleTarjetaSolicitandoConductor =
          false;

          _isSearching = false;
        });
      }

      if (context.mounted) {

        showDialog(

          context: context,

          builder: (context) {

            return AlertDialog(

              shape: RoundedRectangleBorder(

                borderRadius:
                BorderRadius.circular(16),
              ),

              contentPadding:
              const EdgeInsets.fromLTRB(
                20,
                20,
                20,
                10,
              ),

              content: Column(

                mainAxisSize:
                MainAxisSize.min,

                children: [

                  /// 🔥 LOGO
                  Image.asset(

                    'assets/metax_logo.png',

                    height: 70,
                  ),

                  const SizedBox(height: 10),

                  /// 🔥 TÍTULO
                  const Text(

                    "Sin taxis cercanos",

                    textAlign:
                    TextAlign.center,

                    style: TextStyle(

                      fontWeight:
                      FontWeight.w900,

                      fontSize: 18,
                    ),
                  ),

                  const SizedBox(height: 10),

                  /// 🔥 MENSAJE
                  const Text(

                    "No hay taxis disponibles cerca en este momento 🚕\n\nPuedes intentarlo nuevamente en unos segundos.",

                    textAlign:
                    TextAlign.center,

                    style:
                    TextStyle(fontSize: 14),
                  ),
                ],
              ),

              actionsAlignment:
              MainAxisAlignment.center,

              actions: [

                SizedBox(

                  width: double.infinity,

                  child: TextButton(

                    style:
                    TextButton.styleFrom(

                      padding:
                      const EdgeInsets.symmetric(
                        vertical: 12,
                      ),
                    ),

                    onPressed: () =>
                        Navigator.pop(context),

                    child: const Text(

                      "Entendido",

                      style: TextStyle(

                        fontWeight:
                        FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      }

      return;
    }

    /// 🔥 2. SOLO SI HAY CONDUCTORES
    if (mounted) {

      /// 🔥 ACTIVAR MODO BÚSQUEDA
      _controller.buscandoConductor = true;

      setState(() {

        isVisibleTarjetaSolicitandoConductor =
        true;
      });
    }

    /// 🔥 CENTRAR MAPA EN ORIGEN
    await _controller.animateCameraToPosition(

      _controller.fromLatlng.latitude,

      _controller.fromLatlng.longitude,
    );

    final esVip =
        _tipoServicioSeleccionado == 'vip';

    /// 🔥 3. CREAR VIAJE
    bool viajeCreado =
    await _controller.createTravelInfo(

      tipoServicio:
      _tipoServicioSeleccionado,

      valorVipExtra:
      esVip ? _valorVipExtra : 0,

      tarifaFinal:
      tarifaFinalConDescuento,

      metodoPago:
      _metodoPagoSeleccionado,

      caracteristicaVehiculo:
      _caracteristicaSeleccionada,

      /// 🔥 NUEVOS
      recargoNocturno:
      _controller.recargoNocturno,

      recargoDominical:
      _controller.recargoDominical,

      recargoAeropuerto:
      _controller.recargoAeropuerto,

      recargoYellowWoman:
      _controller.recargoYellowWoman,

      promocionId:
      promocionAplicada?.id,

      descuentoPromocion:
      descuentoPromocion,

      tarifaOriginal:
      tarifa!,
    );

    if (!viajeCreado) {

      if (mounted) {

        setState(() {

          isVisibleTarjetaSolicitandoConductor =
          false;

          _isSearching = false;
        });
      }

      return;
    }

    /// 🔥 4. INICIAR BÚSQUEDA
    _controller.getNearbyDrivers();
  }

  Widget _tarjetaSolicitandoConductor() {
    if (!mounted) {
      return Container();
    }

    return Visibility(
      visible: isVisibleTarjetaSolicitandoConductor,
      child: IgnorePointer(
        ignoring: true,
        child: Center(
          child: AnimatedBuilder(
            animation: _waveController,
            builder: (_, __) {
              return Stack(
                alignment: Alignment.center,
                children: [
                  _buildWave(_waveController.value, 0.65),
                  _buildWave(
                    (_waveController.value + 0.33) % 1,
                    0.50,
                  ),
                  _buildWave(
                    (_waveController.value + 0.66) % 1,
                    0.35,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildWave(double progress, double opacity) {
    final screenWidth = MediaQuery.of(context).size.width;

    final size = 70.r + (screenWidth * 1.5 * progress);
    final fade = (1 - progress) * opacity;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFFF5C518).withOpacity(
          fade * 0.12,
        ),
        border: Border.all(
          color: const Color(0xFFE4B600).withOpacity(fade),
          width: 1.8.r,
        ),
      ),
    );
  }

  void _startSearch() {

    if (!mounted) return;

    setState(() {
      _isSearching = true;
    });

    _timerBusqueda?.cancel();
    _reintentosBusqueda = 0;

    _timerBusqueda = Timer.periodic(
      const Duration(seconds: 1),
          (timer) async {

            if (!mounted || !timer.isActive) return;

            if (_controller.busquedaEspecialAgotada &&
                !_controller.serviceAccepted) {

              timer.cancel();
              _controller.busquedaEspecialAgotada = false;

              final esVip = _tipoServicioSeleccionado == 'vip';

              final buscarStandard = await showDialog<bool>(
                context: context,
                barrierDismissible: false,
                builder: (dialogContext) {
                  return AlertDialog(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    title: Text(
                      esVip
                          ? 'Sin vehículos VIP'
                          : 'Sin conductoras disponibles',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    content: Text(
                      esVip
                          ? 'No encontramos vehículos VIP disponibles.\n\n¿Deseas buscar un servicio estándar?'
                          : 'No encontramos conductoras disponibles.\n\n¿Deseas buscar un servicio estándar?',
                      textAlign: TextAlign.center,
                    ),
                    actionsAlignment: MainAxisAlignment.center,
                    actions: [
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primary,
                            foregroundColor: Colors.black,
                          ),
                          onPressed: () {
                            Navigator.pop(dialogContext, true);
                          },
                          child: const Text(
                            'Buscar servicio estándar',
                          ),
                        ),
                      ),
                      SizedBox(
                        width: double.infinity,
                        child: TextButton(
                          onPressed: () {
                            Navigator.pop(dialogContext, false);
                          },
                          child: const Text('Cancelar'),
                        ),
                      ),
                    ],
                  );
                },
              );

              if (!mounted || _controller.serviceAccepted) return;

              final solicitudEliminada =
              await _controller.deleteTravelInfo();

              if (!mounted || _controller.serviceAccepted) return;

              if (!solicitudEliminada) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'No pudimos cerrar la solicitud anterior.',
                    ),
                  ),
                );

                return;
              }

              if (buscarStandard != true) {
                setState(() {
                  isVisibleTarjetaSolicitandoConductor = false;
                  _isSearching = false;
                });

                return;
              }

              final base = _controller.total!.toInt();

              final tarifaStandard =
              (base - descuentoPromocion).clamp(0, base).toInt();

              setState(() {
                _tipoServicioSeleccionado = 'standard';
                _controller.recargoYellowWoman = 0.0;
              });

              final viajeCreado = await _controller.createTravelInfo(
                tipoServicio: 'standard',
                valorVipExtra: 0,
                tarifaFinal: tarifaStandard,
                metodoPago: _metodoPagoSeleccionado,
                caracteristicaVehiculo: _caracteristicaSeleccionada,
                recargoNocturno: _controller.recargoNocturno,
                recargoDominical: _controller.recargoDominical,
                recargoAeropuerto: _controller.recargoAeropuerto,
                recargoYellowWoman: 0.0,
                promocionId: promocionAplicada?.id,
                descuentoPromocion: descuentoPromocion,
                tarifaOriginal: base,
              );

              if (!mounted || _controller.serviceAccepted) return;

              if (!viajeCreado) {
                setState(() {
                  isVisibleTarjetaSolicitandoConductor = false;
                  _isSearching = false;
                });

                return;
              }

              _controller.getNearbyDrivers();
              _startSearch();

              return;
            }

            if (_controller.busquedaEstandarAgotada &&
                !_controller.serviceAccepted) {
              _controller.busquedaEstandarAgotada = false;
              timer.cancel();

              final solicitudEliminada =
              await _controller.deleteTravelInfo();

              if (!mounted || _controller.serviceAccepted) return;

              if (!solicitudEliminada) {
                _controller.busquedaEstandarAgotada = true;
                _startSearch();
                return;
              }


              setState(() {
                isVisibleTarjetaSolicitandoConductor = false;
                _isSearching = false;
              });

              await showDialog<void>(
                context: context,
                barrierDismissible: false,
                builder: (dialogContext) => AlertDialog(
                  title: const Text('Sin taxis disponibles'),
                  content: const Text(
                    'En este momento los conductores están ocupados. '
                        'Puedes intentarlo nuevamente en unos segundos.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: const Text('Entendido'),
                    ),
                  ],
                ),
              );

              return;
            }
        // =========================================================================
        // 🛑 🔥 APAGADOR GLOBAL: Si el controlador detuvo el radar, matamos el timer
        // =========================================================================
        if (!_controller.buscandoConductor) {
          print("⏹️ [VISTA METAX] El controlador apagó el radar. Cancelando Timer de la vista.");
          timer.cancel();
          if (mounted) {
            setState(() {
              isVisibleTarjetaSolicitandoConductor = false;
              _isSearching = false;
            });
          }
          return;
        }
        // =========================================================================

        /// 🌐 INTERNET
        if (!await connectionService.hasInternetConnection()) {
          print("⛔ Sin internet → detener búsqueda");
          timer.cancel();
          if (mounted) {
            setState(() {
              _mensajeBusqueda = "📡 Sin conexión, reconectando...";
              _isSearching = false;
            });
          }
          return;
        }

        /// 🛑 YA ACEPTADO
        if (_controller.serviceAccepted) {
          print("🛑 Servicio aceptado → detener búsqueda");
          timer.cancel();
          return;
        }
        /// 🔥 CICLOS
        _reintentosBusqueda++;
      },
    );
  }

}
