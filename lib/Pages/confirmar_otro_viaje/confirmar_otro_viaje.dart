
import 'package:apptaxis/src/colors/colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AfterCalificationPage extends StatelessWidget {
  const AfterCalificationPage({super.key});

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F6F8),
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          automaticallyImplyLeading: false,
          centerTitle: true,
          toolbarHeight: 70,
          title: Image.asset(
            'assets/logo_metax_combinado.png',
            height: 24,
            fit: BoxFit.contain,
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    24, 32, 24, 24,
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 88,
                        height: 88,
                        decoration: const BoxDecoration(
                          color: Color(0xFFE0F3E8),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.check_circle_outline_rounded,
                          color: Color(0xFF219653),
                          size: 52,
                        ),
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        '¡Gracias por viajar con nosotros!',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF171717),
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Tu viaje ha finalizado correctamente.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15,
                          color: Color(0xFF666666),
                        ),
                      ),
                      const SizedBox(height: 28),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: const Column(
                          children: [
                            Icon(
                              Icons.star_rounded,
                              color: primary,
                              size: 42,
                            ),
                            SizedBox(height: 12),
                            Text(
                              '¡Gracias por calificar!',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF171717),
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Tu opinión nos ayuda a mejorar cada día.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14,
                                height: 1.5,
                                color: Color(0xFF666666),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Acciones inferiores
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  20, 12, 20, 16,
                ),
                child: Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primary,
                          foregroundColor: Colors.black,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius:
                            BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: () {
                          Navigator.pushNamedAndRemoveUntil(
                            context,
                            'map_client',
                                (route) => false,
                          );
                        },
                        icon: const Icon(
                          Icons.local_taxi_outlined,
                        ),
                        label: const Text(
                          'Solicitar otro viaje',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor:
                          const Color(0xFF333333),
                          side: const BorderSide(
                            color: Color(0xFFD1D5DB),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                            BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: () async {
                          await SystemNavigator.pop();
                        },
                        icon: const Icon(Icons.logout_rounded),
                        label: const Text(
                          'Salir de la aplicación',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Nos vemos en tu próximo viaje.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF888888),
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
