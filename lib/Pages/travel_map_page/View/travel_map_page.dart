
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:intl/intl.dart';
import '../../../models/driver.dart';
import '../../../src/colors/colors.dart';
import '../travel_map_controller/travel_map_controller.dart';

class TravelMapPage extends StatefulWidget {
  const TravelMapPage({super.key});

  @override
  State<TravelMapPage> createState() => _TravelMapPageState();
}

class _TravelMapPageState extends State<TravelMapPage> {

  late TravelMapController _controller;
  Driver? driver;



  @override
  void initState() {
    super.initState();
    _controller = TravelMapController();
    SchedulerBinding.instance.addPostFrameCallback((timeStamp) {
      _controller.init(context, refresh);
    });
  }



  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    var screenWidth = MediaQuery.of(context).size.width;
    ScreenUtil.init(context, designSize: const Size(375, 812));
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: grisMapa,
        body: Column(
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _googleMapsWidget(),

                  SafeArea(
                    child: Stack(
                      children: [
                        Positioned(
                          top: 12.r,
                          left: 16.r,
                          child: _buttonCenterPosition(),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            _cajonInformativo(screenWidth),
          ],
        ),
      ),
    );
  }

  IconData _iconoPorEstado(String status) {
    switch (status) {
      case 'Viaje aceptado':
        return Icons.check_circle_outline;

      case 'Conductor en camino':
        return Icons.arrow_forward;

      case 'El Conductor ha llegado':
        return Icons.location_on_outlined;

      case 'El Viaje ha iniciado':
        return Icons.route_outlined;

      case 'Viaje finalizado':
        return Icons.flag_outlined;

      default:
        return Icons.info_outline;
    }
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

  Widget _googleMapsWidget() {
    return GoogleMap(
      mapType: MapType.normal,
      initialCameraPosition: _controller.initialPosition,
      onMapCreated: _controller.onMapCreated,
      rotateGesturesEnabled: false,
      zoomControlsEnabled: false,
      tiltGesturesEnabled: false,
      markers: Set<Marker>.of(_controller.markers.values),
      polylines: _controller.polylines,
    );
  }

  void refresh() {
    if (context.mounted) {
      setState(() {});
    }
  }

  Widget _clickUsuarioServicio() {
    final placaCompleta = _controller.travelInfo?.placa ?? '';

    final placaFormateada = placaCompleta.length == 6
        ? '${placaCompleta.substring(0, 3)}-${placaCompleta.substring(3)}'
        : placaCompleta;

    final puedeVerPerfil = [
      'accepted',
      'driver_on_the_way',
      'driver_is_waiting',
      'client_notificado',
    ].contains(_controller.travelInfo?.status);

    final imagen = _controller.driver?.image;

    return Material(
      color: const Color(0xFFF4F5F7),
      borderRadius: BorderRadius.circular(16.r),
      child: InkWell(
        borderRadius: BorderRadius.circular(16.r),
        onTap: puedeVerPerfil
            ? () => _controller.openBottomSheetDiverInfo()
            : null,
        child: Padding(
          padding: EdgeInsets.all(12.r),
          child: Row(
            children: [
              CircleAvatar(
                radius: 26.r,
                backgroundColor: const Color(0xFFE2E5E8),
                backgroundImage: imagen != null && imagen.isNotEmpty
                    ? NetworkImage(imagen)
                    : null,
                child: imagen == null || imagen.isEmpty
                    ? Icon(
                  Icons.person_outline_rounded,
                  color: Colors.black45,
                  size: 28.r,
                )
                    : null,
              ),

              SizedBox(width: 12.r),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tu conductor',
                      style: TextStyle(
                        fontSize: 11.r,
                        color: Colors.black54,
                        fontWeight: FontWeight.w500,
                      ),
                    ),

                    SizedBox(height: 3.r),

                    Text(
                      _controller.driver?.the01Nombres ?? '',
                      style: TextStyle(
                        fontSize: 18.r,
                        fontWeight: FontWeight.w800,
                        color: negro,
                      ),
                    ),

                    SizedBox(height: 5.r),

                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 9.r,
                        vertical: 4.r,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF1B9),
                        borderRadius: BorderRadius.circular(6.r),
                      ),
                      child: Text(
                        placaFormateada,
                        style: TextStyle(
                          fontSize: 13.r,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                          color: const Color(0xFF403716),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              if (puedeVerPerfil)
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.chevron_right_rounded,
                      color: Colors.black54,
                      size: 25.r,
                    ),

                    Text(
                      'Ver perfil',
                      style: TextStyle(
                        fontSize: 10.r,
                        color: Colors.black54,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buttonCenterPosition() {
    return Material(
      color: Colors.white,
      elevation: 3,
      shadowColor: Colors.black26,
      borderRadius: BorderRadius.circular(14.r),
      child: InkWell(
        onTap: _controller.centerPosition,
        borderRadius: BorderRadius.circular(14.r),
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

  Widget _cajonInformativo(double screenWidth) {

    final formatCurrency = NumberFormat("#,##0", "es_CO");
    final caracteristica =
    _controller.travelInfo?.caracteristicaVehiculo?.trim();

    final mostrarCaracteristica =
        caracteristica != null &&
            caracteristica.isNotEmpty &&
            caracteristica.toLowerCase() != 'no';

    return SafeArea(
      top: false,
      child: Container(
        width: screenWidth,

        padding: EdgeInsets.fromLTRB(
          20.r,
          16.r,
          20.r,
          15.r,
        ),

        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(28.r),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 20.r,
              offset: Offset(0, -4.r),
            ),
          ],
        ),

        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [

            /// HANDLE
            Container(
              width: 45.r,
              height: 5.r,
              decoration: BoxDecoration(
                color: const Color(0xFFDADDE1),
                borderRadius: BorderRadius.circular(20.r),
              ),
            ),

            SizedBox(height: 18.r),

            /// IDENTIFICADOR DEL VIAJE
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
                  'TU VIAJE ESTÁ EN CURSO',
                  style: TextStyle(
                    fontSize: 10.r,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),

            SizedBox(height: 14.r),

            /// ESTADO DEL VIAJE
            Row(
              children: [
                Container(
                  width: 48.r,
                  height: 48.r,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF5ED),
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                  child: Icon(
                    _iconoPorEstado(_controller.currentStatus),
                    color: const Color(0xFF278348),
                    size: 27.r,
                  ),
                ),

                SizedBox(width: 12.r),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _controller.currentStatus,
                        style: TextStyle(
                          fontSize: 22.r,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.6,
                          height: 1.2,
                          color: negro,
                        ),
                      ),

                      SizedBox(height: 4.r),

                      Text(
                        _descripcionEstadoViaje(
                          _controller.currentStatus,
                        ),
                        style: TextStyle(
                          fontSize: 12.r,
                          fontWeight: FontWeight.w500,
                          color: Colors.black54,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            SizedBox(height: 16.r),

            /// INFORMACIÓN DEL CONDUCTOR
            _clickUsuarioServicio(),

            SizedBox(height: 14.r),

            const Divider(
              height: 1,
              thickness: 1,
              color: Color(0xFFEEEEEE),
            ),

            SizedBox(height: 14.r),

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
                        _controller.travelInfo?.to ??
                            'Destino no disponible',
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

            SizedBox(height: 16.r),

            /// 🔹 CARACTERÍSTICA ESPECIAL
            if (mostrarCaracteristica)
              Container(
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.orange),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      color: Colors.orange,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          children: [
                            const TextSpan(
                              text: "Requiere: ",
                              style: TextStyle(fontSize: 13),
                            ),
                            TextSpan(
                              text: caracteristica,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            /// TARIFA Y MÉTODO DE PAGO
            Builder(
              builder: (_) {
                final travel = _controller.travelInfo;

                final total = travel?.totalClientePaga ?? 0;
                final descuento = travel?.tarifaDescuento ?? 0;

                final tienePromo = descuento > 0;
                final esGratis = travel != null && total <= 0;

                final colorTarifa = tienePromo || esGratis
                    ? const Color(0xFF20753B)
                    : negro;

                return Container(
                  width: double.infinity,

                  padding: EdgeInsets.symmetric(
                    horizontal: 14.r,
                    vertical: 12.r,
                  ),

                  decoration: BoxDecoration(
                    color: tienePromo || esGratis
                        ? const Color(0xFFF0F8F2)
                        : const Color(0xFFF4F5F7),
                    borderRadius: BorderRadius.circular(16.r),
                  ),

                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                if (tienePromo) ...[
                                  Image.asset(
                                    'assets/regalo.png',
                                    width: 18.r,
                                    height: 18.r,
                                  ),
                                  SizedBox(width: 6.r),
                                ],

                                Flexible(
                                  child: Text(
                                    tienePromo
                                        ? 'SOLO DEBES PAGAR'
                                        : 'TOTAL DEL VIAJE',
                                    style: TextStyle(
                                      fontSize: 10.r,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.4,
                                      color: tienePromo
                                          ? const Color(0xFF20753B)
                                          : Colors.black54,
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            SizedBox(height: 5.r),

                            Text(
                              travel == null
                                  ? 'Calculando...'
                                  : esGratis
                                  ? 'Viaje gratis 🎉'
                                  : '\$${formatCurrency.format(total)}',
                              style: TextStyle(
                                fontSize: travel == null || esGratis
                                    ? 18.r
                                    : 24.r,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.5,
                                color: colorTarifa,
                              ),
                            ),
                          ],
                        ),
                      ),

                      SizedBox(width: 10.r),

                      Flexible(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.account_balance_wallet_outlined,
                              color: Colors.black54,
                              size: 21.r,
                            ),

                            SizedBox(width: 6.r),

                            Flexible(
                              child: Text(
                                travel?.metodoPago ?? 'Efectivo',
                                style: TextStyle(
                                  fontSize: 13.r,
                                  fontWeight: FontWeight.w600,
                                  color: negro,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            Visibility(
              visible: [
                'accepted',
                'driver_on_the_way',
                'driver_is_waiting',
                'client_notificado',
              ].contains(_controller.travelInfo?.status),

              child: Padding(
                padding: EdgeInsets.only(top: 14.r),
                child: _botonCancelarPremium(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _descripcionEstadoViaje(String status) {
    switch (status) {
      case 'Viaje aceptado':
        return 'Tu conductor ha confirmado el servicio';

      case 'Conductor en camino':
        return 'Tu conductor se dirige hacia tu ubicación';

      case 'El Conductor ha llegado':
        return 'Tu conductor te está esperando';

      case 'El Viaje ha iniciado':
        return 'Disfruta tu viaje hacia el destino';

      case 'Viaje finalizado':
        return 'Gracias por viajar con Meta X';

      default:
        return 'Estamos actualizando la información de tu viaje';
    }
  }

  Widget _botonCancelarPremium() {

    final s =
        _controller.travelInfo?.status ?? '';

    return Visibility(

      visible:

      s == 'accepted' ||

          s == 'driver_on_the_way' ||

          s == 'driver_is_waiting' ||

          s == 'client_notificado',

      child: GestureDetector(

        onTap: () async {

          await _controller.connectionService
              .checkConnectionAndShowCard(

            context,

                () {

              showDialog(

                context: context,

                builder: (BuildContext context) {

                  return AlertDialog(

                    title: Text(

                      'Cancelar Viaje',

                      style: TextStyle(

                        fontSize: 16.r,

                        fontWeight:
                        FontWeight.bold,
                      ),
                    ),

                    content: const Text(

                      '¿En verdad deseas cancelar el viaje?',
                    ),

                    actions: [

                      TextButton(

                        onPressed: () {

                          Navigator.of(context)
                              .pop();
                        },

                        child: const Text('NO'),
                      ),

                      TextButton(

                        onPressed: () {

                          Navigator.of(context)
                              .pop();

                          _controller
                              .cancelTravelByClient();
                        },

                        child: const Text('SI'),
                      ),
                    ],
                  );
                },
              );
            },
          );
        },

        child: Container(
          width: double.infinity,
          height: 48.r,

          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(
              color: const Color(0xFFDADDE1),
              width: 1,
            ),
          ),

          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.close_rounded,
                color: negro,
                size: 18.r,
              ),

              SizedBox(width: 8.r),

              Text(
                'Cancelar viaje',
                style: TextStyle(
                  color: negro,
                  fontSize: 14.r,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }


}
