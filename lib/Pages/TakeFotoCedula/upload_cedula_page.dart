import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../src/colors/colors.dart';
import '../../helpers/conectivity_service.dart';
import 'take_cedula_controller.dart';

class UploadCedulaPage extends StatefulWidget {
  const UploadCedulaPage({super.key});

  @override
  State<UploadCedulaPage> createState() =>
      _UploadCedulaPageState();
}

class _UploadCedulaPageState extends State<UploadCedulaPage> {
  final TakeCedulaController _controller =
  TakeCedulaController();

  final ConnectionService connectionService =
  ConnectionService();

  static const Color _fondo = Color(0xFFF4F5F7);
  static const Color _amarillo = Color(0xFFF5C518);
  static const Color _verde = Color(0xFF20753B);
  static const Color _rojo = Color(0xFFB83B3B);

  String tipoCedula = 'ambas';
  String? mensaje;

  bool _subiendo = false;

  bool get _puedeSubir =>
      tipoCedula == 'ambas'
          ? _controller.hasBoth
          : tipoCedula == 'frontal'
          ? _controller.frontFile != null
          : _controller.backFile != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final args =
    ModalRoute.of(context)?.settings.arguments as Map?;

    tipoCedula = (args?['tipo'] ?? 'ambas').toString();
    mensaje = args?['mensaje'];
  }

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
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _fondo,

      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: 70,

        leading: IconButton(
          onPressed: _subiendo
              ? null
              : () => Navigator.maybePop(context),

          icon: const Icon(
            Icons.arrow_back_rounded,
            color: negro,
          ),
        ),

        title: const Text(
          'Cédula',
          style: TextStyle(
            fontSize: 22,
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
                    const Text(
                      'Verifica tu identidad',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.7,
                        color: negro,
                      ),
                    ),

                    const SizedBox(height: 10),

                    const Text(
                      'Ayúdanos a proteger tu cuenta '
                          'y construir una comunidad más segura.',
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.5,
                        color: Colors.black54,
                      ),
                    ),

                    const SizedBox(height: 16),

                    _informacionSeguridad(),

                    const SizedBox(height: 20),

                    if (mensaje != null &&
                        mensaje!.trim().isNotEmpty) ...[
                      _mensajeRechazo(),
                      const SizedBox(height: 16),
                    ],

                    if (tipoCedula == 'frontal' ||
                        tipoCedula == 'ambas')
                      _cardFoto(
                        titulo: 'Parte delantera',
                        file: _controller.frontFile,
                        onTap: _controller.takeFront,
                      ),

                    if (tipoCedula == 'ambas')
                      const SizedBox(height: 14),

                    if (tipoCedula == 'reverso' ||
                        tipoCedula == 'ambas')
                      _cardFoto(
                        titulo: 'Parte trasera',
                        file: _controller.backFile,
                        onTap: _controller.takeBack,
                      ),

                    const SizedBox(height: 20),

                    const Text(
                      'Asegúrate de que toda la información '
                          'sea visible y esté bien iluminada.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.4,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            if (_puedeSubir || _subiendo)
              _botonSubir(),
          ],
        ),
      ),
    );
  }

  Widget _informacionSeguridad() {
    return Container(
      padding: const EdgeInsets.all(14),

      decoration: BoxDecoration(
        color: const Color(0xFFEAF5ED),
        borderRadius: BorderRadius.circular(16),
      ),

      child: Row(
        children: [
          const Icon(
            Icons.verified_user_outlined,
            color: _verde,
            size: 28,
          ),

          const SizedBox(width: 12),

          const Expanded(
            child: Text(
              'Verificación de identidad',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: _verde,
              ),
            ),
          ),

          TextButton(
            onPressed: _subiendo
                ? null
                : _showInfoSheet,

            style: TextButton.styleFrom(
              foregroundColor: _verde,
            ),

            child: const Text(
              '¿Por qué?',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _mensajeRechazo() {
    return Container(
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
                  'Debes actualizar tu documento',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: _rojo,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  mensaje!,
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

  Widget _cardFoto({
    required String titulo,
    required File? file,
    required VoidCallback onTap,
  }) {
    final tieneFoto = file != null;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  titulo,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: negro,
                  ),
                ),
              ),

              if (tieneFoto)
                const Icon(
                  Icons.check_circle_rounded,
                  color: _verde,
                  size: 23,
                ),
            ],
          ),

          const SizedBox(height: 12),

          ClipRRect(
            borderRadius: BorderRadius.circular(14),

            child: Container(
              width: double.infinity,
              height: tieneFoto ? 180 : 105,
              color: _fondo,

              child: tieneFoto
                  ? Image.file(
                file!,
                fit: BoxFit.contain,
              )
                  : const Column(
                mainAxisAlignment:
                MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.credit_card_rounded,
                    size: 36,
                    color: Colors.black26,
                  ),

                  SizedBox(height: 8),

                  Text(
                    'Fotografía pendiente',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.black45,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          ElevatedButton.icon(
            onPressed: _subiendo ? null : onTap,

            style: ElevatedButton.styleFrom(
              backgroundColor: tieneFoto
                  ? Colors.white
                  : _amarillo,

              foregroundColor: negro,
              elevation: 0,
              minimumSize: const Size(0, 46),

              side: BorderSide(
                color: tieneFoto
                    ? const Color(0xFFDADDE1)
                    : _amarillo,
              ),

              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(13),
              ),
            ),

            icon: const Icon(
              Icons.camera_alt_outlined,
              size: 20,
            ),

            label: Text(
              tieneFoto
                  ? 'Volver a tomar foto'
                  : 'Tomar foto',

              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _botonSubir() {
    return Container(
      width: double.infinity,
      color: Colors.white,

      padding: const EdgeInsets.fromLTRB(
        18, 12, 18, 16,
      ),

      child: ElevatedButton(
        onPressed: _subiendo ? null : _subirCedula,

        style: ElevatedButton.styleFrom(
          backgroundColor: _amarillo,
          foregroundColor: negro,
          elevation: 0,
          minimumSize: const Size(0, 54),

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),

        child: _subiendo
            ? const Row(
          mainAxisAlignment:
          MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: negro,
              ),
            ),

            SizedBox(width: 12),

            Text(
              'Subiendo documento...',
              style: TextStyle(
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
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
              'Subir cédula',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _subirCedula() async {
    if (!_puedeSubir || _subiendo) return;

    setState(() => _subiendo = true);

    try {
      final conectado =
      await connectionService.hasInternetConnection();

      if (!mounted) return;

      if (!conectado) {
        await _alertSinInternet();
        return;
      }

      await _controller.guardarCedula(
        tipo: tipoCedula,
      );
    } finally {
      if (mounted) {
        setState(() => _subiendo = false);
      }
    }
  }

  void _showInfoSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,

      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(28),
        ),
      ),

      builder: (sheetContext) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              22, 4, 22, 24,
            ),

            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment:
              CrossAxisAlignment.stretch,

              children: [
                const Center(
                  child: Icon(
                    Icons.verified_user_outlined,
                    size: 42,
                    color: _verde,
                  ),
                ),

                const SizedBox(height: 14),

                const Text(
                  'Verificación de identidad',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: negro,
                  ),
                ),

                const SizedBox(height: 24),

                _detalleInformacion(
                  titulo: '¿Quién revisa?',
                  descripcion:
                  'Nuestro equipo de verificación '
                      'revisa las fotografías para confirmar '
                      'que la identidad coincide con la cuenta.',
                ),

                const SizedBox(height: 18),

                _detalleInformacion(
                  titulo: '¿Cuánto tarda?',
                  descripcion:
                  'El tiempo de revisión depende '
                      'de la disponibilidad de nuestro equipo.',
                ),

                const SizedBox(height: 18),

                _detalleInformacion(
                  titulo: '¿Qué pasa si no la subes?',
                  descripcion:
                  'Puedes explorar la aplicación, '
                      'pero para continuar con nuevas '
                      'solicitudes te pediremos completar '
                      'la verificación.',
                ),

                const SizedBox(height: 24),

                ElevatedButton(
                  onPressed: () =>
                      Navigator.pop(sheetContext),

                  style: ElevatedButton.styleFrom(
                    backgroundColor: _amarillo,
                    foregroundColor: negro,
                    elevation: 0,
                    minimumSize: const Size(0, 52),

                    shape: RoundedRectangleBorder(
                      borderRadius:
                      BorderRadius.circular(15),
                    ),
                  ),

                  child: const Text(
                    'Entendido',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _detalleInformacion({
    required String titulo,
    required String descripcion,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titulo,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: negro,
          ),
        ),

        const SizedBox(height: 6),

        Text(
          descripcion,
          style: const TextStyle(
            fontSize: 13,
            height: 1.5,
            color: Colors.black54,
          ),
        ),
      ],
    );
  }

  Future<void> _alertSinInternet() {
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