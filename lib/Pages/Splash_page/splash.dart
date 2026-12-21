import 'package:flutter/material.dart';
import '../../helpers/session_manager.dart';
import '../../providers/auth_provider.dart';
import '../../src/colors/colors.dart';
import '../Login_page/login_page.dart';
import '../../helpers/connection_service_instance.dart';
import 'package:flutter/services.dart';



class SplashPage extends StatefulWidget {
  const SplashPage({Key? key}) : super(key: key);

  @override
  _SplashPageState createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late MyAuthProvider _authProvider;
  //final ConnectionService connectionService = ConnectionService();
  // para mostrar sin internet
  bool _esperandoInternet = false;
  String _msgEstado = '';

  bool _navigated = false;



  @override
  void initState() {
    super.initState();
    _authProvider = MyAuthProvider();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1100),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(
      begin: 0.85,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutCubic,
      ),
    );

    _scaleAnimation = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );


    _controller.forward();

    _checkConnectionAndAuthenticate();
  }

  void _checkConnectionAndAuthenticate() async {

    final isLoggedIn = await _authProvider.isUserLoggedIn();

    if (!isLoggedIn) {
      _navigateToLoginPage();
      return;
    }

    setState(() {
      _esperandoInternet = true;
      _msgEstado = 'Verificando conexión...';
    });

    if (!context.mounted) return;

    final okInternet = await connectionService.hasInternetConnection();

    if (!okInternet) {

      if (context.mounted) {
        connectionService.showPersistentConnectionCard(
          context,
              () {
            if (mounted) _checkConnectionAndAuthenticate();
          },
        );
      }

      if (!mounted) return;

      setState(() {
        _esperandoInternet = true;
        _msgEstado = 'Sin internet. Esperando conexión...';
      });

      return;
    }

    connectionService.hide();

    if (!mounted) return;

    setState(() {
      _esperandoInternet = true;
      _msgEstado = 'Validando sesión...';
    });

    try {

      /// ===================================
      /// 1️⃣ Intentar validar como CLIENTE
      /// ===================================
      try {
        await SessionManager.loginGuard(collection: 'Clients');
      } catch (e) {
        final err = e.toString();

        /// ===================================
        /// 2️⃣ Si no existe en Clients → PORTERIA
        /// ===================================
        if (err.contains('PROFILE_NOT_FOUND')) {
          await SessionManager.loginGuard(collection: 'UsuariosPorteria');
        } else {
          rethrow;
        }
      }

      if (!mounted) return;

      setState(() {
        _esperandoInternet = false;
        _msgEstado = '';
      });

      _navigated = true;

      /// Decide navegación final
      _authProvider.checkIfUserIsLogged(context);

    } catch (e) {

      if (!mounted) return;

      final err = e.toString().toLowerCase();

      /// 🔥 1. ERRORES DE RED → NO LOGOUT
      if (err.contains('network') ||
          err.contains('timeout') ||
          err.contains('socket') ||
          err.contains('failed') ||
          err.contains('unavailable') ||
          err.contains('connection')) {

        if (context.mounted) {
          connectionService.showPersistentConnectionCard(
            context,
                () {
              if (mounted) _checkConnectionAndAuthenticate();
            },
          );
        }

        setState(() {
          _esperandoInternet = true;
          _msgEstado =
          'Conexión inestable. Reintentando validar tu sesión...';
        });

        return;
      }

      /// 🔥 2. USUARIO SIN PERFIL
      if (err.contains('profile_not_found')) {

        if (!mounted) return;

        setState(() {
          _esperandoInternet = false;
          _msgEstado = '';
        });

        _navigated = true;

        Navigator.pushNamedAndRemoveUntil(
          context,
          'register',
              (_) => false,
        );

        return;
      }

      /// 🔴 3. ERROR REAL → LOGIN
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            err.contains('ya hay una sesión activa')
                ? 'Tu cuenta ya está abierta en otro dispositivo. Cierra sesión allá o espera 1 minuto e intenta de nuevo.'
                : 'No se pudo validar tu sesión. Intenta nuevamente.',
          ),
        ),
      );

      _navigateToLoginPage();
    }
  }

  void _navigateToLoginPage() {
    if (_navigated) return;
    _navigated = true;

    Future.delayed(const Duration(seconds: 2), () {
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const LoginPage()),
      );
    });
  }


  @override
  void dispose() {
    _controller.dispose();
    connectionService.hide();
    super.dispose();
  }


  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: Color(0xFFF4BE00),
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: primary,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // Fondo amarillo degradado
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFFFFE66A),
                    Color(0xFFFFD600),
                    Color(0xFFF4BE00),
                  ],
                  stops: [0.0, 0.55, 1.0],
                ),
              ),
            ),

            // Decoración superior
            Positioned(
              top: -110,
              right: -110,
              child: IgnorePointer(
                child: Container(
                  width: 290,
                  height: 290,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withOpacity(0.25),
                      width: 1.5,
                    ),
                  ),
                  child: Center(
                    child: Container(
                      width: 235,
                      height: 235,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withOpacity(0.25),
                          width: 1.5,
                        ),
                      ),
                      child: Center(
                        child: Container(
                          width: 180,
                          height: 180,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withOpacity(0.25),
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Decoración inferior
            Positioned(
              bottom: 30,
              left: -180,
              child: IgnorePointer(
                child: Container(
                  width: 340,
                  height: 340,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.black.withOpacity(0.05),
                      width: 1.5,
                    ),
                  ),
                  child: Center(
                    child: Container(
                      width: 280,
                      height: 280,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.black.withOpacity(0.05),
                          width: 1.5,
                        ),
                      ),
                      child: Center(
                        child: Container(
                          width: 220,
                          height: 220,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.black.withOpacity(0.05),
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Contenido principal
            SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 30,
                          vertical: 20,
                        ),
                        child: ScaleTransition(
                          scale: _scaleAnimation,
                          child: FadeTransition(
                            opacity: _controller,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // Logo original Meta X
                                Image.asset(
                                  'assets/imagen_splash.png',
                                  width: 230,
                                  height: 230,
                                  fit: BoxFit.contain,
                                ),

                                const SizedBox(height: 12),

                                Container(
                                  width: 36,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF171717),
                                    borderRadius:
                                    BorderRadius.circular(10),
                                  ),
                                ),

                                const SizedBox(height: 22),

                                const Text(
                                  'Porque cada viaje\nes importante.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Color(0xFF171717),
                                    fontSize: 23,
                                    fontWeight: FontWeight.w800,
                                    height: 1.25,
                                    letterSpacing: -0.5,
                                  ),
                                ),

                                const SizedBox(height: 34),

                                // Indicador de carga minimalista
                                SizedBox(
                                  width: 76,
                                  height: 4,
                                  child: ClipRRect(
                                    borderRadius:
                                    BorderRadius.circular(10),
                                    child: LinearProgressIndicator(
                                      backgroundColor:
                                      Colors.black.withOpacity(0.10),
                                      valueColor:
                                      const AlwaysStoppedAnimation<Color>(
                                        Color(0xFF171717),
                                      ),
                                    ),
                                  ),
                                ),

                                const SizedBox(height: 16),

                                // Estado real de la conexión
                                SizedBox(
                                  height: 54,
                                  child: Text(
                                    _esperandoInternet
                                        ? _msgEstado
                                        : 'Iniciando Meta X...',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Color(0xFF554800),
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Alianza institucional
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      20, 12, 20, 26,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 70,
                          height: 1,
                          color: Colors.black.withOpacity(0.15),
                        ),

                        const SizedBox(height: 16),

                        const Text(
                          'En alianza con',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF554800),
                          ),
                        ),

                        const SizedBox(height: 5),

                        const Text(
                          'ASPROVESPULMETA',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.8,
                            color: Color(0xFF171717),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }


}
