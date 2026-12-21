import 'dart:io';

import 'package:apptaxis/Pages/TakeFotoPerfil/take_foto_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../helpers/conectivity_service.dart';
import '../../src/colors/colors.dart';

class TakeFotoPerfil extends StatefulWidget {
  const TakeFotoPerfil({super.key});

  @override
  State<TakeFotoPerfil> createState() =>
      _TakeFotoPerfilState();
}

class _TakeFotoPerfilState extends State<TakeFotoPerfil> {
  final TakeFotoController _controller =
  TakeFotoController();

  final ConnectionService connectionService =
  ConnectionService();

  static const Color _fondo = Color(0xFFF4F5F7);
  static const Color _amarillo = Color(0xFFF5C518);
  static const Color _verde = Color(0xFF20753B);
  static const Color _rojo = Color(0xFFB83B3B);

  bool _verificandoConexion = false;

  bool get _tieneFoto =>
      _controller.pickedFile != null &&
          _controller.pickedFile?.name != 'asd';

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
    connectionService.dispose();
    super.dispose();
  }

  void refresh() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final args =
    ModalRoute.of(context)?.settings.arguments as Map?;

    final String? mensaje = args?['mensaje'];

    return PopScope(
      canPop: false,

      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Debes tomar la foto para continuar.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      },

      child: Scaffold(
        backgroundColor: _fondo,

        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          toolbarHeight: 70,
          automaticallyImplyLeading: false,

          title: const Text(
            'Foto de perfil',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w800,
              color: negro,
            ),
          ),

          actions: [
            Container(
              margin: const EdgeInsets.only(right: 16),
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
                height: 22,
                fit: BoxFit.contain,
              ),
            ),
          ],
        ),

        body: SafeArea(
          top: false,
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    18, 24, 18, 20,
                  ),

                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.stretch,

                    children: [
                      if (mensaje != null &&
                          mensaje.trim().isNotEmpty) ...[
                        _mensajeRechazo(mensaje),
                        const SizedBox(height: 18),
                      ],

                      const Text(
                        '¡Queremos conocerte!',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.7,
                          color: negro,
                        ),
                      ),

                      const SizedBox(height: 10),

                      const Text(
                        'Agrega una fotografía a tu perfil.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.black54,
                          height: 1.4,
                        ),
                      ),

                      const SizedBox(height: 24),

                      _cajonFotoPerfil(),

                      const SizedBox(height: 14),

                      _instruccionesFoto(),
                    ],
                  ),
                ),
              ),

              _botones(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _mensajeRechazo(String mensaje) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),

      decoration: BoxDecoration(
        color: const Color(0xFFFFF1F1),
        borderRadius: BorderRadius.circular(16),
      ),

      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: _rojo,
            size: 23,
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                const Text(
                  'Debes actualizar tu fotografía',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: _rojo,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  mensaje,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: _rojo,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _cajonFotoPerfil() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
      ),

      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(4),

            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: _tieneFoto
                    ? _verde
                    : _amarillo,
                width: 2,
              ),
            ),

            child: ClipOval(
              child: SizedBox(
                width: 160,
                height: 160,

                child: _tieneFoto
                    ? Image.file(
                  File(
                    _controller.pickedFile!.path,
                  ),
                  fit: BoxFit.cover,
                )
                    : Image.asset(
                  'assets/foto_perfil.png',
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),

          const SizedBox(height: 16),

          Row(
            mainAxisAlignment:
            MainAxisAlignment.center,

            children: [
              if (_tieneFoto) ...[
                const Icon(
                  Icons.check_circle_rounded,
                  size: 19,
                  color: _verde,
                ),

                const SizedBox(width: 7),
              ],

              Text(
                _tieneFoto
                    ? 'Foto capturada'
                    : 'Tu foto de perfil',

                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: _tieneFoto
                      ? _verde
                      : Colors.black54,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _instruccionesFoto() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          const Text(
            'Recomendaciones',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: negro,
            ),
          ),

          const SizedBox(height: 16),

          _recomendacion(
            icono: Icons.face_retouching_natural,
            texto: 'Muestra todo tu rostro.',
          ),

          const SizedBox(height: 14),

          _recomendacion(
            icono: Icons.wb_sunny_outlined,
            texto: 'Busca una buena iluminación.',
          ),

          const SizedBox(height: 14),

          _recomendacion(
            icono: Icons.person_outline_rounded,
            texto: 'Incluye parte de tus hombros.',
          ),
        ],
      ),
    );
  }

  Widget _recomendacion({
    required IconData icono,
    required String texto,
  }) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,

          decoration: BoxDecoration(
            color: const Color(0xFFFFF6D5),
            borderRadius: BorderRadius.circular(11),
          ),

          child: Icon(
            icono,
            size: 21,
            color: negro,
          ),
        ),

        const SizedBox(width: 12),

        Expanded(
          child: Text(
            texto,
            style: const TextStyle(
              fontSize: 13,
              height: 1.4,
              fontWeight: FontWeight.w500,
              color: negro,
            ),
          ),
        ),
      ],
    );
  }

  Widget _botones() {
    return Container(
      width: double.infinity,
      color: Colors.white,

      padding: const EdgeInsets.fromLTRB(
        18, 12, 18, 16,
      ),

      child: Column(
        children: [
          SizedBox(
            width: double.infinity,

            child: ElevatedButton.icon(
              onPressed: _verificandoConexion
                  ? null
                  : () {
                _controller.takePicture();
              },

              style: ElevatedButton.styleFrom(
                backgroundColor: _tieneFoto
                    ? Colors.white
                    : _amarillo,

                foregroundColor: negro,
                elevation: 0,
                minimumSize: const Size(0, 52),

                side: BorderSide(
                  color: _tieneFoto
                      ? const Color(0xFFDADDE1)
                      : _amarillo,
                ),

                shape: RoundedRectangleBorder(
                  borderRadius:
                  BorderRadius.circular(15),
                ),
              ),

              icon: const Icon(
                Icons.camera_alt_outlined,
                size: 22,
              ),

              label: Text(
                _tieneFoto
                    ? 'Volver a tomar foto'
                    : 'Tomar foto',

                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),

          if (_tieneFoto) ...[
            const SizedBox(height: 10),

            SizedBox(
              width: double.infinity,

              child: ElevatedButton(
                onPressed: _verificandoConexion
                    ? null
                    : _subirFoto,

                style: ElevatedButton.styleFrom(
                  backgroundColor: _amarillo,
                  foregroundColor: negro,
                  elevation: 0,
                  minimumSize: const Size(0, 54),

                  shape: RoundedRectangleBorder(
                    borderRadius:
                    BorderRadius.circular(15),
                  ),
                ),

                child: _verificandoConexion
                    ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: negro,
                  ),
                )
                    : const Row(
                  mainAxisAlignment:
                  MainAxisAlignment.center,

                  children: [
                    Icon(
                      Icons.cloud_upload_outlined,
                      size: 22,
                    ),

                    SizedBox(width: 10),

                    Text(
                      'Subir foto',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight:
                        FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _subirFoto() async {
    if (!_tieneFoto || _verificandoConexion) return;

    setState(() => _verificandoConexion = true);

    try {
      final conectado =
      await connectionService.hasInternetConnection();

      if (!mounted) return;

      if (conectado) {
        _controller.guardarFotoPerfil();
      } else {
        await alertSinInternet();
      }
    } finally {
      if (mounted) {
        setState(() => _verificandoConexion = false);
      }
    }
  }

  Future<void> alertSinInternet() {
    return showDialog<void>(
      context: context,

      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),

          title: const Text(
            'Sin Internet',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: negro,
            ),
          ),

          content: const Text(
            'Por favor, verifica tu conexión '
                'e inténtalo nuevamente.',
          ),

          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext),

              child: const Text(
                'Entendido',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: negro,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}