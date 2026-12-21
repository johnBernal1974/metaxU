import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:pin_code_fields/pin_code_fields.dart';

import '../../helpers/conectivity_service.dart';
import '../../src/colors/colors.dart';
import 'login_controler.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final LoginController _controller = LoginController();

  final ConnectionService connectionService =
  ConnectionService();

  final GlobalKey _otpSectionKey = GlobalKey();

  bool _showLoginForm = false;
  bool _solicitandoCodigo = false;
  bool _verificandoCodigo = false;

  static const Color _fondo = Color(0xFFF4F5F7);
  static const Color _amarillo = Color(0xFFF5C518);

  @override
  void initState() {
    super.initState();

    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      _controller.init(context, () {
        if (mounted) setState(() {});
      });
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    connectionService.dispose();
    super.dispose();
  }

  bool get _ocupado =>
      _solicitandoCodigo ||
          _verificandoCodigo ||
          _controller.sendingOtp ||
          _controller.verifyingOtp;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _controller.key,
      backgroundColor: _fondo,

      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: 76,
        automaticallyImplyLeading: false,

        leading: _showLoginForm
            ? IconButton(
          tooltip: 'Regresar',
          onPressed: _ocupado
              ? null
              : _regresarBienvenida,
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: negro,
            size: 25,
          ),
        )
            : null,

        centerTitle: true,

        title: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            color: secundary,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Image.asset(
            'assets/logo_metax_combinado.png',
            height: 28,
            fit: BoxFit.contain,
          ),
        ),
      ),

      body: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 460,
            ),
            child: SingleChildScrollView(
              keyboardDismissBehavior:
              ScrollViewKeyboardDismissBehavior.onDrag,

              padding: const EdgeInsets.fromLTRB(
                20, 28, 20, 24,
              ),

              child: _showLoginForm
                  ? _formularioIngreso()
                  : _bienvenida(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _bienvenida() {
    return Column(
      children: [
        const Text(
          'Tu próximo viaje\ncomienza aquí',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w900,
            letterSpacing: -1,
            height: 1.15,
            color: negro,
          ),
        ),

        const SizedBox(height: 14),

        const Text(
          'Muévete por la ciudad de manera '
              'fácil con Meta X.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 15,
            height: 1.5,
            color: Colors.black54,
          ),
        ),

        const SizedBox(height: 32),

        _tarjeta(
          child: Column(
            children: [
              _botonPrincipal(
                texto: 'Crear cuenta',
                onPressed: _crearCuenta,
              ),

              const SizedBox(height: 12),

              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () {
                    setState(() {
                      _showLoginForm = true;
                    });
                  },

                  style: OutlinedButton.styleFrom(
                    foregroundColor: negro,
                    minimumSize: const Size(0, 54),
                    side: const BorderSide(
                      color: Color(0xFFDADDE1),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius:
                      BorderRadius.circular(15),
                    ),
                  ),

                  child: const Text(
                    'Iniciar sesión',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 18),

              const Text(
                '¿Ya tienes una cuenta? Ingresa con '
                    'tu número de celular.',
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

        const SizedBox(height: 36),

        _piePantalla(
          icono: Icons.verified_user_outlined,
          texto: 'Tu movilidad, nuestra prioridad.',
        ),
      ],
    );
  }

  Widget _formularioIngreso() {
    final otpEnviado = _controller.otpEnviado;

    return Column(
      children: [
        _iconoPrincipal(
          Icons.phone_android_rounded,
          size: 80,
        ),

        const SizedBox(height: 20),

        const Text(
          '¡Qué bueno verte!',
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
          'Ingresa el número de celular '
              'asociado a tu cuenta.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            height: 1.5,
            color: Colors.black54,
          ),
        ),

        const SizedBox(height: 24),

        _tarjeta(
          child: Column(
            crossAxisAlignment:
            CrossAxisAlignment.start,
            children: [
              const Text(
                'Número de celular',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: negro,
                ),
              ),

              const SizedBox(height: 10),

              TextField(
                controller:
                _controller.celularController,

                focusNode:
                _controller.celularFocusNode,

                enabled: !_ocupado,

                keyboardType: TextInputType.phone,

                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: negro,
                ),

                decoration: InputDecoration(
                  hintText: 'Ingresa tu número',

                  errorText: _controller.celularError,

                  prefixIcon: const Icon(
                    Icons.phone_outlined,
                    color: Colors.black54,
                  ),

                  filled: true,
                  fillColor: _fondo,

                  contentPadding:
                  const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 17,
                  ),

                  border: OutlineInputBorder(
                    borderRadius:
                    BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),

                  focusedBorder: OutlineInputBorder(
                    borderRadius:
                    BorderRadius.circular(14),
                    borderSide: const BorderSide(
                      color: _amarillo,
                      width: 1.5,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 14),

              _botonSolicitarCodigo(),

              if (_controller.otpError != null) ...[
                const SizedBox(height: 12),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF1F1),
                    borderRadius:
                    BorderRadius.circular(12),
                  ),
                  child: Text(
                    _controller.otpError!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFB83B3B),
                    ),
                  ),
                ),
              ],

              if (otpEnviado) ...[
                const Divider(
                  height: 36,
                  color: Color(0xFFE4E6E9),
                ),

                _seccionOtp(),
              ],
            ],
          ),
        ),

        const SizedBox(height: 24),

        _piePantalla(
          icono: Icons.lock_outline_rounded,
          texto: 'Acceso mediante código de verificación.',
        ),
      ],
    );
  }

  Widget _botonSolicitarCodigo() {
    final enviando =
        _solicitandoCodigo || _controller.sendingOtp;

    final bloqueado = _controller.deviceBlocked;

    final esperandoReenvio =
        _controller.otpEnviado &&
            !_controller.canResend;

    final String texto;

    if (bloqueado) {
      texto =
      'Espera ${_controller.deviceBlockSeconds}s';
    } else if (enviando) {
      texto = 'Enviando código...';
    } else if (esperandoReenvio) {
      texto =
      'Reenviar en ${_controller.resendSeconds}s';
    } else if (_controller.otpEnviado) {
      texto = 'Reenviar código';
    } else {
      texto = 'Solicitar código';
    }

    final habilitado =
        !_ocupado &&
            !bloqueado &&
            !esperandoReenvio;

    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed:
        habilitado ? _solicitarCodigo : null,

        style: ElevatedButton.styleFrom(
          backgroundColor:
          const Color(0xFFFFF1B9),

          foregroundColor: negro,

          disabledBackgroundColor:
          const Color(0xFFF0F1F3),

          disabledForegroundColor:
          Colors.black45,

          elevation: 0,

          minimumSize: const Size(0, 48),

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),

        child: Row(
          mainAxisAlignment:
          MainAxisAlignment.center,
          children: [
            if (enviando) ...[
              const SizedBox(
                width: 17,
                height: 17,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: negro,
                ),
              ),

              const SizedBox(width: 10),
            ],

            Flexible(
              child: Text(
                texto,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _seccionOtp() {
    final verificando =
        _verificandoCodigo ||
            _controller.verifyingOtp;

    return Column(
      key: _otpSectionKey,

      crossAxisAlignment:
      CrossAxisAlignment.start,

      children: [
        const Text(
          'Código de verificación',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: negro,
          ),
        ),

        const SizedBox(height: 7),

        const Text(
          'Ingresa el código de 6 dígitos.',
          style: TextStyle(
            fontSize: 12,
            color: Colors.black54,
          ),
        ),

        const SizedBox(height: 18),

        LayoutBuilder(
          builder: (context, constraints) {
            final ancho =
            ((constraints.maxWidth - 24) / 6)
                .clamp(20.0, 48.0)
                .toDouble();

            return PinCodeTextField(
              appContext: context,

              controller: _controller.otpController,
              focusNode: _controller.otpFocusNode,

              autoFocus: false,
              length: 6,

              keyboardType: TextInputType.number,

              autoDisposeControllers: false,

              enableActiveFill: true,

              animationType: AnimationType.scale,

              animationDuration:
              const Duration(milliseconds: 200),

              cursorColor: negro,

              enabled: !_ocupado,

              textStyle: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: verificando
                    ? Colors.black38
                    : negro,
              ),

              pinTheme: PinTheme(
                shape: PinCodeFieldShape.box,

                borderRadius:
                BorderRadius.circular(12),

                fieldHeight: 54,
                fieldWidth: ancho,

                activeColor: _amarillo,
                selectedColor: _amarillo,

                inactiveColor:
                const Color(0xFFDADDE1),

                activeFillColor: verificando
                    ? _fondo
                    : Colors.white,

                selectedFillColor: Colors.white,
                inactiveFillColor: _fondo,

                borderWidth: 1.2,
              ),

              onChanged: (_) {
                if (!mounted) return;

                setState(() {
                  _controller.otpError = null;
                });
              },

              onCompleted: (_) {
                _verificarCodigo();
              },
            );
          },
        ),

        const SizedBox(height: 12),

        _botonPrincipal(
          texto: 'Iniciar sesión',

          cargando: verificando,

          onPressed:
          !_ocupado && _controller.isOtpComplete
              ? _verificarCodigo
              : null,
        ),

        if (verificando) ...[
          const SizedBox(height: 12),

          const Center(
            child: Text(
              'Verificando código...',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.black54,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _tarjeta({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
      ),
      child: child,
    );
  }

  Widget _iconoPrincipal(
      IconData icono, {
        required double size,
      }) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: Color(0xFFFFF1B9),
        shape: BoxShape.circle,
      ),
      child: Icon(
        icono,
        size: size * 0.52,
        color: negro,
      ),
    );
  }

  Widget _botonPrincipal({
    required String texto,
    required VoidCallback? onPressed,
    bool cargando = false,
  }) {
    return SizedBox(
      width: double.infinity,

      child: ElevatedButton(
        onPressed: cargando ? null : onPressed,

        style: ElevatedButton.styleFrom(
          backgroundColor: _amarillo,
          foregroundColor: negro,
          elevation: 0,

          disabledBackgroundColor:
          const Color(0xFFE4E6E9),

          disabledForegroundColor:
          Colors.black38,

          minimumSize: const Size(0, 54),

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),

        child: cargando
            ? const SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: negro,
          ),
        )
            : Text(
          texto,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  Widget _piePantalla({
    required IconData icono,
    required String texto,
  }) {
    return Column(
      children: [
        Icon(
          icono,
          size: 26,
          color: Colors.black38,
        ),

        const SizedBox(height: 10),

        Text(
          texto,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 12,
            height: 1.4,
            color: Colors.black38,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  void _regresarBienvenida() {
    if (_ocupado) return;

    FocusScope.of(context).unfocus();

    _controller.resetOtpFlow();

    setState(() {
      _showLoginForm = false;
    });
  }

  Future<bool> _validarInternet() async {
    final conectado =
    await connectionService.hasInternetConnection();

    if (!mounted) return false;

    if (!conectado) {
      await alertSinInternet();
      return false;
    }

    return true;
  }

  Future<void> _crearCuenta() async {
    FocusScope.of(context).unfocus();

    if (!await _validarInternet()) return;
    if (!mounted) return;

    Navigator.pushNamed(context, 'register');
  }

  Future<void> _solicitarCodigo() async {
    if (_ocupado || _controller.deviceBlocked) return;

    if (_controller.otpEnviado &&
        !_controller.canResend) {
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() => _solicitandoCodigo = true);

    try {
      if (!await _validarInternet()) return;
      if (!mounted) return;

      await _controller.enviarOtp();

      if (!mounted) return;

      if (_controller.otpEnviado) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _scrollToOtp();
        });
      }
    } finally {
      if (mounted) {
        setState(() => _solicitandoCodigo = false);
      }
    }
  }

  Future<void> _verificarCodigo() async {
    if (_ocupado || !_controller.isOtpComplete) return;

    FocusScope.of(context).unfocus();

    setState(() => _verificandoCodigo = true);

    try {
      if (!await _validarInternet()) return;
      if (!mounted) return;

      await _controller.verificarOtpYEntrar();
    } finally {
      if (mounted) {
        setState(() => _verificandoCodigo = false);
      }
    }
  }

  void _scrollToOtp() {
    final ctx = _otpSectionKey.currentContext;

    if (ctx == null) return;

    Scrollable.ensureVisible(
      ctx,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      alignment: 0.3,
    );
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
            style: TextStyle(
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