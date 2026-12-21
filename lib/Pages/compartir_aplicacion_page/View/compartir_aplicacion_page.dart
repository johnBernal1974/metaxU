import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../src/colors/colors.dart';

class CompartirAplicacionpage extends StatelessWidget {
  const CompartirAplicacionpage({super.key});

  static const String _linkCliente =
      'https://play.google.com/store/apps/details?id=com.app_taxis.apptaxis';

  static const String _linkConductor =
      'https://play.google.com/store/apps/details?id=com.apptaxxic.apptaxisc';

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
                'Compartir app',
                style: TextStyle(
                  fontSize: 20,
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
            18, 24, 18, 24,
          ),
          child: Column(
            children: [
              Container(
                width: 84,
                height: 84,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFF1B9),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.share_rounded,
                  size: 40,
                  color: negro,
                ),
              ),

              const SizedBox(height: 18),

              const Text(
                'Los buenos viajes\nse comparten',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.7,
                  height: 1.2,
                  color: negro,
                ),
              ),

              const SizedBox(height: 10),

              const Text(
                'Invita a tus amigos y familiares a '
                    'formar parte de Meta X.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: Colors.black54,
                ),
              ),

              const SizedBox(height: 26),

              _tarjetaAplicacion(
                context: context,
                titulo: 'Meta X Cliente',
                descripcion:
                'Solicita tu taxi de manera fácil.',
                icono: 'assets/icono_app_client.png',
                qr: 'assets/qr_metax_cliente.png',
                mensaje:
                '¡Viaja con Meta X! 🚕\n'
                    'Descarga Meta X Cliente y solicita '
                    'tu taxi de manera fácil.\n\n'
                    '$_linkCliente',
              ),

              const SizedBox(height: 14),

              _tarjetaAplicacion(
                context: context,
                titulo: 'Meta X Conductor',
                descripcion:
                'Conduce y genera ingresos.',
                icono: 'assets/icono_app_driver.png',
                qr: 'assets/qrConductor.png',
                mensaje:
                '¡Conduce con Meta X! 🚕\n'
                    'Descarga Meta X Conductor y empieza '
                    'a manejar con nosotros.\n\n'
                    '$_linkConductor',
              ),

              const SizedBox(height: 30),

              const Text(
                'Sigamos creciendo juntos.',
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

  Widget _tarjetaAplicacion({
    required BuildContext context,
    required String titulo,
    required String descripcion,
    required String icono,
    required String qr,
    required String mensaje,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.asset(
                  icono,
                  width: 60,
                  height: 60,
                  fit: BoxFit.contain,
                ),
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
                        letterSpacing: -0.3,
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
            ],
          ),

          const SizedBox(height: 18),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () =>
                  _compartirWhatsApp(context, mensaje),

              icon: Image.asset(
                'assets/icono_whatsapp.png',
                width: 22,
                height: 22,
              ),

              label: const Text(
                'Compartir por WhatsApp',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),

              style: ElevatedButton.styleFrom(
                elevation: 0,
                backgroundColor:
                const Color(0xFFE5F4E9),
                foregroundColor:
                const Color(0xFF20753B),
                minimumSize: const Size(0, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
            ),
          ),

          const SizedBox(height: 10),

          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () =>
                  _mostrarQR(context, titulo, qr),

              icon: const Icon(
                Icons.qr_code_rounded,
                size: 21,
              ),

              label: const Text(
                'Mostrar código QR',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),

              style: OutlinedButton.styleFrom(
                foregroundColor: negro,
                minimumSize: const Size(0, 48),
                side: const BorderSide(
                  color: Color(0xFFDADDE1),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _compartirWhatsApp(
      BuildContext context,
      String mensaje,
      ) async {
    final uri = Uri.parse(
      'https://wa.me/?text=${Uri.encodeComponent(mensaje)}',
    );

    try {
      final abierto = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (abierto) return;
    } catch (_) {
      // Se informa al usuario si no se pudo abrir.
    }

    if (!context.mounted) return;

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: const Text(
            'No pudimos compartir',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: negro,
            ),
          ),
          content: const Text(
            'Comprueba que WhatsApp esté disponible '
                'en tu dispositivo e inténtalo nuevamente.',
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

  void _mostrarQR(
      BuildContext context,
      String titulo,
      String assetPath,
      ) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        titulo,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: negro,
                        ),
                      ),
                    ),

                    IconButton(
                      tooltip: 'Cerrar',
                      onPressed: () =>
                          Navigator.pop(dialogContext),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: negro,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                const Text(
                  'Escanea este código con la cámara '
                      'de tu celular para descargar la app.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: Colors.black54,
                  ),
                ),

                const SizedBox(height: 18),

                Image.asset(
                  assetPath,
                  width: 280,
                  fit: BoxFit.contain,
                ),

                const SizedBox(height: 18),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () =>
                        Navigator.pop(dialogContext),
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                      const Color(0xFFF5C518),
                      foregroundColor: negro,
                      elevation: 0,
                      minimumSize: const Size(0, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius:
                        BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Listo',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                      ),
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
}