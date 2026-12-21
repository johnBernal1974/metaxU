import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../src/colors/colors.dart';

class EliminarCuentaPage extends StatelessWidget {
  const EliminarCuentaPage({super.key});

  static final Uri _url = Uri.parse(
    'https://metax.com.co/baja.html',
  );

  static const Color _rojo = Color(0xFFB83B3B);

  Future<void> _abrirLink(BuildContext context) async {
    try {
      final abierto = await launchUrl(
        _url,
        mode: LaunchMode.externalApplication,
      );

      if (abierto) return;
    } catch (_) {
      // Se informa al usuario si no se pudo abrir.
    }

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'No pudimos abrir la información de eliminación.',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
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
                'Eliminar cuenta',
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
            18, 30, 18, 24,
          ),
          child: Column(
            children: [
              Container(
                width: 94,
                height: 94,
                decoration: const BoxDecoration(
                  color: Color(0xFFFCE8E8),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.person_remove_outlined,
                  size: 48,
                  color: _rojo,
                ),
              ),

              const SizedBox(height: 22),

              const Text(
                '¿Deseas eliminar tu cuenta?',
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

              const Text(
                'Consulta el procedimiento para solicitar '
                    'la eliminación de tu cuenta de Meta X.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: Colors.black54,
                ),
              ),

              const SizedBox(height: 30),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF1F1),
                            borderRadius:
                            BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.description_outlined,
                            size: 27,
                            color: _rojo,
                          ),
                        ),

                        const SizedBox(width: 12),

                        const Expanded(
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Eliminación de cuenta',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: negro,
                                ),
                              ),

                              SizedBox(height: 5),

                              Text(
                                'Información y procedimiento.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.black54,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    const Divider(
                      height: 1,
                      color: Color(0xFFEEEEEE),
                    ),

                    const SizedBox(height: 16),

                    const Text(
                      'En nuestra página web encontrarás '
                          'las instrucciones para solicitar '
                          'la eliminación de tu cuenta.',
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.5,
                        color: Colors.black54,
                      ),
                    ),

                    const SizedBox(height: 22),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => _abrirLink(context),

                        icon: const Icon(
                          Icons.open_in_new_rounded,
                          size: 20,
                        ),

                        label: const Text(
                          'Consultar procedimiento',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),

                        style: ElevatedButton.styleFrom(
                          backgroundColor: _rojo,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          minimumSize: const Size(0, 50),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                            BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    const Center(
                      child: Text(
                        'Se abrirá en tu navegador.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.black45,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              const Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: 8,
                ),
                child: Row(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 20,
                      color: Colors.black38,
                    ),

                    SizedBox(width: 10),

                    Expanded(
                      child: Text(
                        'Consultar esta información no elimina '
                            'automáticamente tu cuenta.',
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.5,
                          color: Colors.black54,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}