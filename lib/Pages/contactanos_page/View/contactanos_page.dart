import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../src/colors/colors.dart';
import '../contactanos_controller/contactanos_controller.dart';

class ContactanosPage extends StatefulWidget {
  const ContactanosPage({super.key});

  @override
  State<ContactanosPage> createState() =>
      _ContactanosPageState();
}

class _ContactanosPageState extends State<ContactanosPage> {
  final ContactanosController _controller =
  ContactanosController();

  @override
  void initState() {
    super.initState();

    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _controller.init(context);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
                'Contáctanos',
                style: TextStyle(
                  fontSize: 21,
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
                height: 22,
                fit: BoxFit.contain,
              ),
            ),
          ],
        ),
      ),

      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            18, 30, 18, 24,
          ),
          child: Column(
            children: [
              Container(
                width: 94,
                height: 94,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFF1B9),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.support_agent_rounded,
                  size: 48,
                  color: negro,
                ),
              ),

              const SizedBox(height: 22),

              const Text(
                'Estamos para ayudarte',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.7,
                  height: 1.2,
                  color: negro,
                ),
              ),

              const SizedBox(height: 12),

              const Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: 10,
                ),
                child: Text(
                  'Nuestro equipo de atención está a tu '
                      'disposición. Elige cómo quieres '
                      'comunicarte con nosotros.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: Colors.black54,
                  ),
                ),
              ),

              const SizedBox(height: 30),

              _canalAtencion(
                titulo: 'Llámanos',
                descripcion:
                'Habla con nuestro equipo de atención.',
                colorFondo: const Color(0xFFFFF1B9),
                icono: const Icon(
                  Icons.phone_rounded,
                  size: 28,
                  color: negro,
                ),
                onTap: _realizarLlamada,
              ),

              const SizedBox(height: 12),

              _canalAtencion(
                titulo: 'WhatsApp',
                descripcion:
                'Escríbenos y cuéntanos cómo '
                    'podemos ayudarte.',
                colorFondo: const Color(0xFFE5F4E9),
                icono: Image.asset(
                  'assets/icono_whatsapp.png',
                  width: 30,
                  height: 30,
                ),
                onTap: _openWhatsApp,
              ),

              const SizedBox(height: 38),

              const Icon(
                Icons.favorite_border_rounded,
                color: Colors.black38,
                size: 27,
              ),

              const SizedBox(height: 10),

              const Text(
                'Tu tranquilidad también es parte del viaje.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Colors.black38,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _canalAtencion({
    required String titulo,
    required String descripcion,
    required Color colorFondo,
    required Widget icono,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 58,
                height: 58,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colorFondo,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: icono,
              ),

              const SizedBox(width: 14),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Text(
                      titulo,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: negro,
                      ),
                    ),

                    const SizedBox(height: 5),

                    Text(
                      descripcion,
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.4,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              const Icon(
                Icons.chevron_right_rounded,
                color: Colors.black38,
                size: 24,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _realizarLlamada() async {
    final telefono =
        _controller.whatsappAtencionCliente?.trim() ?? '';

    if (telefono.isEmpty) {
      _mostrarMensaje(
        'Atención al cliente',
        'El número de atención no está disponible '
            'en este momento.',
      );
      return;
    }

    final uri = Uri(
      scheme: 'tel',
      path: telefono,
    );

    try {
      final abierto = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!abierto && mounted) {
        _mostrarMensaje(
          'No pudimos iniciar la llamada',
          'No fue posible abrir la aplicación de teléfono.',
        );
      }
    } catch (_) {
      if (!mounted) return;

      _mostrarMensaje(
        'No pudimos iniciar la llamada',
        'No fue posible abrir la aplicación de teléfono.',
      );
    }
  }

  Future<void> _openWhatsApp() async {
    final telefono =
        _controller.whatsappAtencionCliente?.trim() ?? '';

    if (telefono.isEmpty) {
      _mostrarMensaje(
        'Atención al cliente',
        'El número de WhatsApp no está disponible '
            'en este momento.',
      );
      return;
    }

    final digitos = telefono.replaceAll(
      RegExp(r'[^0-9]'),
      '',
    );

    final String numero;

    if (digitos.length == 10) {
      numero = '57$digitos';
    } else if (
    digitos.length == 12 &&
        digitos.startsWith('57')) {
      numero = digitos;
    } else {
      _mostrarMensaje(
        'Atención al cliente',
        'El número de WhatsApp no está disponible '
            'en este momento.',
      );
      return;
    }

    final nombre =
        _controller.client?.nombres.trim() ?? '';

    final mensaje = nombre.isEmpty
        ? 'Hola Meta X, requiero de su asistencia.'
        : 'Hola Meta X, mi nombre es $nombre '
        'y requiero de su asistencia.';

    final uri = Uri.parse(
      'whatsapp://send?phone=$numero'
          '&text=${Uri.encodeQueryComponent(mensaje)}',
    );

    try {
      final abierto = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!abierto && mounted) {
        _mostrarMensaje(
          'No pudimos abrir WhatsApp',
          'Comprueba que WhatsApp esté instalado '
              'en tu dispositivo.',
        );
      }
    } catch (_) {
      if (!mounted) return;

      _mostrarMensaje(
        'No pudimos abrir WhatsApp',
        'Comprueba que WhatsApp esté instalado '
            'en tu dispositivo.',
      );
    }
  }

  void _mostrarMensaje(String titulo, String mensaje) {
    if (!mounted) return;

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Text(
            titulo,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: negro,
            ),
          ),
          content: Text(
            mensaje,
            style: const TextStyle(
              fontSize: 14,
              height: 1.4,
              color: Colors.black54,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext),
              child: const Text(
                'Entendido',
                style: TextStyle(
                  color: negro,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}