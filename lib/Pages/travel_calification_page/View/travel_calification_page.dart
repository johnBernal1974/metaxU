
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:intl/intl.dart';

import '../../../helpers/conectivity_service.dart';
import '../../../src/colors/colors.dart';
import '../travel_calification_controller/travel_calification_controller.dart';

class TravelCalificationPage extends StatefulWidget {
  const TravelCalificationPage({super.key});

  @override
  State<TravelCalificationPage> createState() =>
      _TravelCalificationPageState();
}

class _TravelCalificationPageState
    extends State<TravelCalificationPage> {

  final TravelCalificationController _controller =
  TravelCalificationController();

  final ConnectionService connectionService =
  ConnectionService();

  final ScrollController _scrollController =
  ScrollController();

  final _money = NumberFormat.currency(
    locale: 'es_CO',
    symbol: '\$',
    decimalDigits: 0,
    customPattern: '¤#,##0',
  );

  bool isLoading = false;

  static const Color _verde = Color(0xFF20753B);
  static const Color _amarillo = Color(0xFFF5C518);
  static const Color _fondo = Color(0xFFF4F5F7);

  @override
  void initState() {
    super.initState();

    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _controller.init(context, refresh);
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    connectionService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final viaje = _controller.travelHistory;

    return PopScope(
      canPop: false,
      child: Scaffold(
        key: _controller.key,
        backgroundColor: _fondo,
        body: SafeArea(
          child: Column(
            children: [
              Container(
                width: double.infinity,
                color: Colors.white,
                padding: const EdgeInsets.symmetric(
                  vertical: 16,
                ),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: secundary,
                      borderRadius:
                      BorderRadius.circular(12),
                    ),
                    child: Image.asset(
                      'assets/logo_metax_combinado.png',
                      height: 25,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),

              Expanded(
                child: viaje == null
                    ? const Center(
                  child: CircularProgressIndicator(
                    color: gris,
                  ),
                )
                    : ListView(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(
                    16, 20, 16, 20,
                  ),
                  keyboardDismissBehavior:
                  ScrollViewKeyboardDismissBehavior
                      .onDrag,
                  children: [
                    _encabezado(),

                    const SizedBox(height: 22),

                    _recorrido(),

                    const SizedBox(height: 12),

                    _tarifa(),

                    const SizedBox(height: 12),

                    _valoracion(),
                  ],
                ),
              ),

              _botones(),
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

  Widget _encabezado() {
    return Column(
      children: [
        Container(
          width: 66,
          height: 66,
          decoration: const BoxDecoration(
            color: Color(0xFFE5F4E9),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.check_rounded,
            size: 40,
            color: _verde,
          ),
        ),

        const SizedBox(height: 14),

        const Text(
          '¡Llegaste a tu destino!',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.7,
            height: 1.2,
            color: negro,
          ),
        ),

        const SizedBox(height: 8),

        const Text(
          'Gracias por viajar con Meta X.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            color: Colors.black54,
          ),
        ),
      ],
    );
  }

  Widget _recorrido() {
    final viaje = _controller.travelHistory;

    return _tarjeta(
      child: Column(
        children: [
          _puntoRecorrido(
            titulo: 'ORIGEN',
            direccion: viaje?.from ?? '',
            icono: Icons.radio_button_checked_rounded,
            color: _verde,
          ),

          const Divider(
            height: 26,
            color: Color(0xFFEEEEEE),
          ),

          _puntoRecorrido(
            titulo: 'DESTINO',
            direccion: viaje?.to ?? '',
            icono: Icons.location_on_rounded,
            color: const Color(0xFFD6A800),
          ),
        ],
      ),
    );
  }

  Widget _puntoRecorrido({
    required String titulo,
    required String direccion,
    required IconData icono,
    required Color color,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Icon(
            icono,
            size: 23,
            color: color,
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
                  letterSpacing: 0.6,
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
                  height: 1.4,
                  color: negro,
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
    final totalCliente =
        viaje?.totalClientePaga ?? tarifa;

    final tienePromo = descuento > 0;

    final total = tienePromo
        ? totalCliente
        : tarifa;

    final esGratis = total <= 0;

    final colorTotal = tienePromo || esGratis
        ? _verde
        : negro;

    return _tarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Resumen del pago',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: negro,
            ),
          ),

          const SizedBox(height: 16),

          if (tienePromo) ...[
            _filaPago(
              titulo: 'Valor del viaje',
              valor: _money.format(tarifa),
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
              color: tienePromo || esGratis
                  ? const Color(0xFFF0F8F2)
                  : _fondo,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                Text(
                  esGratis
                      ? 'TU VIAJE ES GRATIS'
                      : 'DEBES PAGAR',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                    color: colorTotal,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  esGratis
                      ? 'Viaje gratis'
                      : _money.format(total),
                  style: TextStyle(
                    fontSize: 29,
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
                        color: _verde,
                      ),

                      const SizedBox(width: 8),

                      Expanded(
                        child: Text(
                          esGratis
                              ? '¡Meta X invitó tu viaje!'
                              : 'Disfrutaste un bono Meta X.',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _verde,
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
    return Row(
      children: [
        if (promocion) ...[
          const Icon(
            Icons.card_giftcard_rounded,
            size: 17,
            color: _verde,
          ),

          const SizedBox(width: 6),
        ],

        Expanded(
          child: Text(
            titulo,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: promocion
                  ? _verde
                  : Colors.black54,
            ),
          ),
        ),

        Text(
          valor,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: promocion ? _verde : negro,
          ),
        ),
      ],
    );
  }

  Widget _valoracion() {
    final rating =
    (_controller.calification ?? 0).toDouble();

    return _tarjeta(
      child: Column(
        children: [
          const Text(
            '¿Cómo estuvo tu viaje?',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              color: negro,
            ),
          ),

          const SizedBox(height: 7),

          const Text(
            'Califica la atención de tu conductor.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: Colors.black54,
            ),
          ),

          const SizedBox(height: 20),

          _ratingBar(),

          const SizedBox(height: 14),

          Text(
            _mensajeCalificacion(rating),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: rating >= 4
                  ? _verde
                  : Colors.black54,
            ),
          ),

          if (rating > 0) ...[
            const Divider(
              height: 32,
              color: Color(0xFFEEEEEE),
            ),

            _feedbackDinamico(),
          ],
        ],
      ),
    );
  }

  String _mensajeCalificacion(double rating) {
    if (rating == 0) {
      return 'Selecciona las estrellas';
    }

    if (rating == 5) {
      return '¡Excelente servicio!';
    }

    if (rating >= 4) {
      return '¡Muy buen servicio!';
    }

    if (rating >= 3) {
      return 'Podemos mejorar';
    }

    if (rating >= 2) {
      return 'Lamentamos tu experiencia';
    }

    return 'Queremos mejorar tu experiencia';
  }

  Widget _ratingBar() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final itemSize =
        ((constraints.maxWidth - 40) / 5)
            .clamp(24.0, 42.0)
            .toDouble();

        return RatingBar.builder(
          initialRating:
          (_controller.calification ?? 0)
              .toDouble(),

          itemCount: 5,
          itemSize: itemSize,
          direction: Axis.horizontal,
          allowHalfRating: true,
          ignoreGestures: isLoading,

          itemPadding: const EdgeInsets.symmetric(
            horizontal: 4,
          ),

          unratedColor: const Color(0xFFDADDE1),

          itemBuilder: (context, _) => const Icon(
            Icons.star_rounded,
            color: _amarillo,
          ),

          onRatingUpdate: (rating) {
            final primeraCalificacion =
                (_controller.calification ?? 0) == 0 &&
                    rating > 0;

            setState(() {
              _controller.calification = rating;

              if (rating >= 4) {
                _controller.aspectosNegativos.clear();
              } else {
                _controller.aspectosPositivos.clear();
              }
            });

            // Desplazar automáticamente para mostrar
            // las opciones y el campo de comentarios.
            if (primeraCalificacion) {
              WidgetsBinding.instance
                  .addPostFrameCallback((_) {
                if (!mounted ||
                    !_scrollController.hasClients) {
                  return;
                }

                _scrollController.animateTo(
                  _scrollController
                      .position.maxScrollExtent,
                  duration: const Duration(
                    milliseconds: 450,
                  ),
                  curve: Curves.easeInOutCubic,
                );
              });
            }
          },
        );
      },
    );
  }

  Widget _feedbackDinamico() {
    final esPositiva =
        (_controller.calification ?? 0) >= 4;

    final opciones = esPositiva
        ? _controller.opcionesPositivas
        : _controller.opcionesNegativas;

    final seleccionadas = esPositiva
        ? _controller.aspectosPositivos
        : _controller.aspectosNegativos;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          esPositiva
              ? '¿Qué fue lo que más te gustó?'
              : '¿Qué ocurrió durante el servicio?',
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: negro,
          ),
        ),

        const SizedBox(height: 14),

        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: opciones.map((opcion) {
            final seleccionado =
            seleccionadas.contains(opcion);

            return FilterChip(
              label: Text(opcion),
              selected: seleccionado,
              showCheckmark: true,
              checkmarkColor: negro,
              backgroundColor: _fondo,
              selectedColor: const Color(0xFFFFF1B9),

              labelStyle: TextStyle(
                fontSize: 12,
                fontWeight: seleccionado
                    ? FontWeight.w700
                    : FontWeight.w500,
                color: negro,
              ),

              side: BorderSide(
                color: seleccionado
                    ? _amarillo
                    : const Color(0xFFE4E6E9),
              ),

              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),

              onSelected: isLoading
                  ? null
                  : (selected) {
                setState(() {
                  if (selected) {
                    seleccionadas.add(opcion);
                  } else {
                    seleccionadas.remove(opcion);
                  }
                });
              },
            );
          }).toList(),
        ),

        const SizedBox(height: 18),

        TextField(
          controller: _controller.comentarioController,
          enabled: !isLoading,
          maxLines: 3,
          textCapitalization:
          TextCapitalization.sentences,

          style: const TextStyle(
            fontSize: 14,
            color: negro,
          ),

          decoration: InputDecoration(
            hintText: esPositiva
                ? '¿Qué fue lo mejor del servicio?'
                : '¿En qué debe mejorar el conductor?',

            hintStyle: const TextStyle(
              fontSize: 13,
              color: Colors.black45,
            ),

            filled: true,
            fillColor: _fondo,

            contentPadding: const EdgeInsets.all(14),

            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ],
    );
  }

  Widget _botones() {
    final puedeCalificar =
        !isLoading &&
            _controller.travelHistory != null &&
            (_controller.calification ?? 0) > 0;

    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(
        16, 12, 16, 16,
      ),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: puedeCalificar
              ? _enviarCalificacion
              : null,

          style: ElevatedButton.styleFrom(
            backgroundColor: _amarillo,
            foregroundColor: negro,
            disabledBackgroundColor:
            const Color(0xFFE4E6E9),
            disabledForegroundColor: Colors.black38,
            elevation: 0,
            minimumSize: const Size(0, 54),

            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),

          child: isLoading
              ? const SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: negro,
            ),
          )
              : const Text(
            'Enviar calificación',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _enviarCalificacion() async {
    if (isLoading) return;

    FocusScope.of(context).unfocus();

    setState(() => isLoading = true);

    try {
      await connectionService.checkConnectionAndShowCard(
        context,
            () async {
          if (!mounted) return;

          await _controller.calificate();
        },
      );
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  void refresh() {
    if (mounted) {
      setState(() {});
    }
  }
}
