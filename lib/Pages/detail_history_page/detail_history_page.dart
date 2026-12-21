import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../src/colors/colors.dart';
import 'detail_history_Controller/detail_history_controller.dart';

class DetailHistoryPage extends StatefulWidget {
  const DetailHistoryPage({super.key});

  @override
  State<DetailHistoryPage> createState() =>
      _DetailHistoryPageState();
}

class _DetailHistoryPageState extends State<DetailHistoryPage> {
  final DetailHistoryController _controller =
  DetailHistoryController();

  final _money = NumberFormat.currency(
    locale: 'es_CO',
    symbol: '\$',
    decimalDigits: 0,
    customPattern: '¤#,##0',
  );

  @override
  void initState() {
    super.initState();

    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _controller.init(context, refresh);
    });
  }

  @override
  Widget build(BuildContext context) {
    final viaje = _controller.travelHistory;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F5F7),

      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: 70,
        automaticallyImplyLeading: false,
        titleSpacing: 16,

        title: Row(
          children: [
            Material(
              color: const Color(0xFFF4F5F7),
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => Navigator.pop(context),
                child: const SizedBox(
                  width: 44,
                  height: 44,
                  child: Icon(
                    Icons.arrow_back_rounded,
                    color: negro,
                    size: 23,
                  ),
                ),
              ),
            ),

            const SizedBox(width: 12),

            const Expanded(
              child: Text(
                'Detalle del viaje',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                  color: negro,
                ),
              ),
            ),

            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                color: secundary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Image.asset(
                'assets/logo_metax_combinado.png',
                height: 20,
                fit: BoxFit.contain,
              ),
            ),
          ],
        ),
      ),

      body: SafeArea(
        top: false,
        child: viaje == null
            ? const Center(
          child: CircularProgressIndicator(
            color: gris,
          ),
        )
            : SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            16, 20, 16, 24,
          ),
          child: Column(
            children: [
              _encabezadoViaje(),
              const SizedBox(height: 20),

              _conductor(),
              const SizedBox(height: 12),

              _recorrido(),
              const SizedBox(height: 12),

              _tarifa(),
              const SizedBox(height: 12),

              _calificacion(),
              const SizedBox(height: 26),

              const Text(
                'Gracias por viajar con Meta X.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Colors.black38,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tarjeta({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: child,
    );
  }

  Widget _titulo(String texto) {
    return Text(
      texto,
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w800,
        color: negro,
        letterSpacing: -0.3,
      ),
    );
  }

  Widget _encabezadoViaje() {
    return Column(
      children: [
        Container(
          width: 58,
          height: 58,
          decoration: const BoxDecoration(
            color: Color(0xFFE5F4E9),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.check_rounded,
            size: 34,
            color: Color(0xFF20753B),
          ),
        ),

        const SizedBox(height: 12),

        const Text(
          'Viaje finalizado',
          style: TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.6,
            color: negro,
          ),
        ),

        const SizedBox(height: 5),

        Text(
          'Viaje N.º '
              '${_controller.travelHistory?.numeroViaje ?? ''}',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.black54,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _conductor() {
    final driver = _controller.driver;

    final nombre =
    '${driver?.the01Nombres ?? ''} '
        '${driver?.the02Apellidos ?? ''}'.trim();

    final foto = driver?.image ?? '';

    final placaOriginal =
        _controller.travelHistory?.placa ?? '';

    final placa = placaOriginal.length == 6
        ? '${placaOriginal.substring(0, 3)}-'
        '${placaOriginal.substring(3)}'
        : placaOriginal;

    return _tarjeta(
      child: Row(
        children: [
          CircleAvatar(
            radius: 34,
            backgroundColor: const Color(0xFFF4F5F7),
            backgroundImage: foto.isNotEmpty
                ? CachedNetworkImageProvider(foto)
                : null,
            child: foto.isEmpty
                ? const Icon(
              Icons.person_outline_rounded,
              color: Colors.black38,
              size: 34,
            )
                : null,
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Tu conductor',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.black54,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  nombre.isEmpty
                      ? 'Conductor'
                      : nombre,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: negro,
                    height: 1.2,
                  ),
                ),

                const SizedBox(height: 8),

                if (placa.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF1B9),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      placa,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: Color(0xFF403716),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatearFecha(Timestamp? fecha) {
    if (fecha == null) return 'Sin información';

    return DateFormat(
      'dd MMM yyyy · hh:mm a',
      'es_CO',
    ).format(fecha.toDate());
  }

  Widget _recorrido() {
    final viaje = _controller.travelHistory;

    return _tarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _titulo('Tu recorrido'),

          const SizedBox(height: 20),

          _puntoRecorrido(
            icono: Icons.radio_button_checked_rounded,
            color: const Color(0xFF20753B),
            titulo: 'ORIGEN',
            direccion: viaje?.from ?? '',
            fecha: _formatearFecha(viaje?.inicioViaje),
          ),

          const Divider(
            height: 28,
            color: Color(0xFFEEEEEE),
          ),

          _puntoRecorrido(
            icono: Icons.location_on_rounded,
            color: const Color(0xFFD6A800),
            titulo: 'DESTINO',
            direccion: viaje?.to ?? '',
            fecha: _formatearFecha(viaje?.finalViaje),
          ),
        ],
      ),
    );
  }

  Widget _puntoRecorrido({
    required IconData icono,
    required Color color,
    required String titulo,
    required String direccion,
    required String fecha,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(
            icono,
            color: color,
            size: 24,
          ),
        ),

        const SizedBox(width: 12),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                titulo,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.7,
                  color: Colors.black45,
                ),
              ),

              const SizedBox(height: 5),

              Text(
                direccion.isEmpty
                    ? 'Sin información'
                    : direccion,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: negro,
                  height: 1.4,
                ),
              ),

              const SizedBox(height: 6),

              Text(
                fecha,
                style: const TextStyle(
                  fontSize: 11,
                  color: Colors.black54,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _tarifa() {
    final viaje = _controller.travelHistory;

    final tarifa = viaje?.tarifa ?? 0;
    final descuento = viaje?.tarifaDescuento ?? 0;
    final totalClientePaga =
        viaje?.totalClientePaga ?? tarifa;

    final tienePromo = descuento > 0;
    final esGratis =
        tienePromo && totalClientePaga <= 0;

    final tarifaInicial =
        viaje?.tarifaInicial ?? tarifa;

    final valorOriginal = tienePromo
        ? tarifaInicial
        : tarifa;

    final colorTotal = tienePromo
        ? const Color(0xFF20753B)
        : negro;

    return _tarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _titulo('Resumen del pago'),

          const SizedBox(height: 18),

          if (tienePromo) ...[
            _filaPago(
              titulo: 'Valor del viaje',
              valor: _money.format(valorOriginal),
            ),

            const SizedBox(height: 12),

            _filaPago(
              titulo: 'Bono Meta X',
              valor: '- ${_money.format(descuento)}',
              promocion: true,
            ),

            const SizedBox(height: 16),
          ],

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: tienePromo
                  ? const Color(0xFFF0F8F2)
                  : const Color(0xFFF4F5F7),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'TOTAL PAGADO',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                    color: colorTotal,
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  esGratis
                      ? 'Viaje gratis'
                      : _money.format(totalClientePaga),
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.7,
                    color: colorTotal,
                  ),
                ),

                if (tienePromo) ...[
                  const SizedBox(height: 10),

                  Row(
                    children: [
                      const Icon(
                        Icons.card_giftcard_rounded,
                        size: 18,
                        color: Color(0xFF20753B),
                      ),

                      const SizedBox(width: 8),

                      Expanded(
                        child: Text(
                          esGratis
                              ? '¡Meta X invitó tu viaje!'
                              : 'Meta X cubrió parte de tu viaje.',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF20753B),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _filaPago({
    required String titulo,
    required String valor,
    bool promocion = false,
  }) {
    final color = promocion
        ? const Color(0xFF20753B)
        : negro;

    return Row(
      children: [
        if (promocion) ...[
          Icon(
            Icons.card_giftcard_rounded,
            size: 17,
            color: color,
          ),
          const SizedBox(width: 6),
        ],

        Expanded(
          child: Text(
            titulo,
            style: TextStyle(
              fontSize: 13,
              color: promocion
                  ? color
                  : Colors.black54,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),

        Text(
          valor,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _calificacion() {
    final valor =
        _controller.travelHistory?.calificacionAlConductor;

    final calificacion =
    double.tryParse(valor?.toString() ?? '');

    final tieneCalificacion =
        calificacion != null &&
            calificacion > 0 &&
            calificacion <= 5;

    return _tarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _titulo('Tu calificación'),

          const SizedBox(height: 14),

          if (tieneCalificacion)
            Row(
              children: [
                ...List.generate(5, (index) {
                  final diferencia =
                      calificacion! - index;

                  return Padding(
                    padding: const EdgeInsets.only(
                      right: 4,
                    ),
                    child: Icon(
                      diferencia >= 1
                          ? Icons.star_rounded
                          : diferencia >= 0.5
                          ? Icons.star_half_rounded
                          : Icons.star_border_rounded,
                      color: const Color(0xFFF5C518),
                      size: 28,
                    ),
                  );
                }),

                const Spacer(),

                Text(
                  calificacion!.toStringAsFixed(1),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: negro,
                  ),
                ),
              ],
            )
          else
            const Text(
              'Sin calificación registrada.',
              style: TextStyle(
                fontSize: 13,
                color: Colors.black54,
              ),
            ),
        ],
      ),
    );
  }

  void refresh() {
    if (mounted) {
      setState(() {});
    }
  }
}