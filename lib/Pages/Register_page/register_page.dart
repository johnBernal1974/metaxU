import 'dart:async';

import 'package:apptaxis/providers/auth_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'dart:core';

import '../../helpers/DateHelpers.dart';
import '../../helpers/check_phone_role_helper.dart';
import '../../helpers/conectivity_service.dart';
import '../../helpers/snackbar.dart';
import '../../providers/client_provider.dart';
import '../../src/colors/colors.dart';
import 'package:apptaxis/models/client.dart';

import '../TakeFotoPerfil/take_foto_perfil_page.dart';
import 'package:pin_code_fields/pin_code_fields.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({Key? key}) : super(key: key);

  @override
  _RegisterPageState createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  GlobalKey<ScaffoldState> key = GlobalKey<ScaffoldState>();
  final PageController _pageController = PageController();
  final ConnectionService connectionService = ConnectionService();

  int _currentPage = 0;
  late MyAuthProvider _authProvider;
  late ClientProvider _clientProvider;

  // Focus
  final FocusNode _nameFocusNode = FocusNode();
  final FocusNode _apellidosFocusNode = FocusNode();
  final FocusNode _celularFocusNode = FocusNode();
  final FocusNode _otpFocusNode = FocusNode();

  // Datos
  String? name;
  String? apellidos;
  String? celular;

  // OTP
  String? _verificationId;
  String? _otpCode;
  bool _otpSent = false;
  bool _otpVerified = false;

  // Pregunta
  String? selectedQuestion;
  String? answer;

  bool _isValidName(String value) {
    final regex = RegExp(r"^[a-zA-ZáéíóúÁÉÍÓÚñÑ ]+$");
    return regex.hasMatch(value.trim());
  }

  // Errores
  String? nameError;
  String? apellidosError;
  String? celularError;
  String? otpError;
  String? answerError;
  String? questionError;

  String? codigoReferido;
  String? referidoError;

  // Controllers
  final TextEditingController nameController = TextEditingController();
  final TextEditingController apellidosController = TextEditingController();
  final TextEditingController celularController = TextEditingController();
  final TextEditingController otpController = TextEditingController();
  final TextEditingController answerController = TextEditingController();

  final TextEditingController referidoController = TextEditingController();

  final List<String> questions = [
    'Nombre de tu mascota',
    'Nombre de tu abuelo materno',
    '¿Cuál es el nombre de tu profesor favorito?',
  ];

  bool _isLoading = false;
  bool _sendingOtp = false;
  bool _verifyingOtp = false;

  Timer? _resendTimer;
  int _resendSeconds = 0; // 0 = ya puede reenviar
  static const int _resendCooldown = 30; // segundos

  static const int _totalPages = 6; // total pasos = 6 (páginas 0..5)

  bool get _isOtpComplete => (otpController.text.trim().length == 6);

  bool _alreadyRegistered = false;

  @override
  void initState() {
    super.initState();
    SchedulerBinding.instance.addPostFrameCallback((_) async {
      _authProvider = MyAuthProvider();
      _clientProvider = ClientProvider();
      _checkConnection();

      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final existing = await _clientProvider.getById(user.uid);

        // ✅ Si NO hay doc, obligamos OTP de nuevo:
        if (existing == null) {
          await FirebaseAuth.instance.signOut();
          if (!mounted) return;
          // se queda en página 0, normal
          return;
        }

        // ✅ Si SÍ hay doc, entonces no debería estar en register realmente,
        // pero por si llega aquí, redirige al flujo normal:
        if (!mounted) return;
        _authProvider.checkIfUserIsLogged(context);
        return;
      }
    });
  }

  void _startResendCooldown() {
    _resendTimer?.cancel();

    setState(() => _resendSeconds = _resendCooldown);

    _resendTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_resendSeconds <= 1) {
        t.cancel();
        setState(() => _resendSeconds = 0);
      } else {
        setState(() => _resendSeconds--);
      }
    });
  }

  String _maskNumber(String number) {
    final digits = number.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 4) return number;
    // 3001234567 -> 300****567
    return digits.replaceRange(3, digits.length - 3, '****');
  }

  Future<void> _checkConnection() async {
    await connectionService.checkConnectionAndShowCard(context, () {
      setState(() {});
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final args = ModalRoute.of(context)?.settings.arguments as Map?;

    final phone = args?['phone'] as String?;

    if (phone != null && celularController.text.isEmpty) {
      final clean = phone.replaceAll(RegExp(r'\D'), ''); // deja solo dígitos
      final cel10 = clean.startsWith('57') && clean.length >= 12
          ? clean.substring(2) // quita 57 si viene pegado
          : clean;

      celularController.text = cel10;
      celular = cel10; // importante para que tu variable también quede limpia
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    apellidosController.dispose();
    celularController.dispose();
    otpController.dispose();
    answerController.dispose();
    referidoController.dispose();

    _nameFocusNode.dispose();
    _apellidosFocusNode.dispose();
    _celularFocusNode.dispose();
    _otpFocusNode.dispose();
    _resendTimer?.cancel();
    _deviceBlockTimer?.cancel();

    _pageController.dispose();
    connectionService.dispose();

    super.dispose();
  }

  // =========================
  // Helpers OTP
  // =========================
  String _normalizeCel10(String raw) => raw.replaceAll(RegExp(r'\D'), '');
  String _toE164Colombia(String cel10) => '+57$cel10';

  Future<void> _sendOtp() async {
    if (_sendingOtp || _deviceBlocked) return;

    setState(() {
      celularError = null;
      otpError = null;
      _otpVerified = false;
      _otpSent = false;
    });

    final cel10 = _normalizeCel10(celularController.text);
    if (cel10.isEmpty) {
      setState(() => celularError = "Por favor ingresa tu número de celular.");
      return;
    }
    if (cel10.length != 10) {
      setState(() => celularError = "Este número de celular NO es válido.");
      return;
    }

    final hasConnection = await connectionService.hasInternetConnection();
    if (!hasConnection) {
      await alertSinInternet();
      return;
    }

    setState(() => _sendingOtp = true);

    Timer? failSafe;
    void stopLoading() {
      failSafe?.cancel();
      if (mounted) setState(() => _sendingOtp = false);
    }

    failSafe = Timer(const Duration(seconds: 25), () {
      if (!mounted) return;
      setState(() {
        _sendingOtp = false;
        otpError = "No pudimos enviar el código. Intenta de nuevo.";
      });
    });

    try {
      // =========================
      // ✅ 1) GATE (INTENTO SIGNUP)
      //    Si ya existe, hacemos fallback a LOGIN
      // =========================
      bool allowOtp = false;
      bool isExistingClient = false;

      try {
        await checkPhoneRoleBeforeOtp(
          cel10: cel10,
          targetRole: "client",
          action: "signup",
        );
        allowOtp = true; // nuevo cliente permitido
      } catch (e) {
        final msg = e.toString().replaceFirst('Exception: ', '').toLowerCase();

        // Si ya existe como cliente -> fallback a login (permitir OTP para entrar)
        final looksLikeAlreadyExists =
            msg.contains('ya está registrado') ||
                msg.contains('ya tienes cuenta') ||
                msg.contains('inicia sesión') ||
                msg.contains('already') ||
                msg.contains('exists');

        if (looksLikeAlreadyExists) {
          try {
            await checkPhoneRoleBeforeOtp(
              cel10: cel10,
              targetRole: "client",
              action: "login",
            );
            allowOtp = true;
            isExistingClient = true;
          } catch (e2) {
            stopLoading();
            final msg2 = e2.toString().replaceFirst('Exception: ', '');
            setState(() => otpError = msg2.isNotEmpty ? msg2 : "No pudimos validar el número.");
            return;
          }
        } else {
          // otros casos (ej: es conductor, etc.) -> bloquear
          stopLoading();
          setState(() => otpError = e.toString().replaceFirst('Exception: ', ''));
          return;
        }
      }

      if (!allowOtp) {
        stopLoading();
        setState(() => otpError = "No puedes continuar con este número.");
        return;
      }

      // =========================
      // ✅ 2) ENVÍO OTP
      // =========================
      final phone = _toE164Colombia(cel10);

      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: phone,
        timeout: const Duration(seconds: 60),

        verificationCompleted: (PhoneAuthCredential credential) async {
          try {
            final cred = await FirebaseAuth.instance.signInWithCredential(credential);
            final user = cred.user;
            if (!mounted || user == null) {
              stopLoading();
              return;
            }

            stopLoading();

            setState(() {
              _otpSent = true;
              _otpVerified = true;
              otpError = null;
            });

            // Si era existente, entra directo
            if (isExistingClient) {
              _authProvider.checkIfUserIsLogged(context);
              return;
            }

            // si no era existente, continúa registro
            final redirected = await _redirectIfAlreadyRegistered(user);
            if (redirected) return;

            await _goToPage(2);
          } catch (_) {
            stopLoading();
          }
        },

        verificationFailed: (FirebaseAuthException e) {
          if (!mounted) return;
          stopLoading();

          String msg;
          if (e.code == 'too-many-requests') {
            msg =
            "Por seguridad, se bloqueó temporalmente el envío de códigos en este dispositivo.\nIntenta de nuevo más tarde.";
            _startDeviceBlockCooldown();
          } else {
            msg = e.message ?? "No se pudo enviar el código. Intenta de nuevo.";
          }

          setState(() => otpError = msg);

          if (kDebugMode) {
            print("❌ verificationFailed: ${e.code} | ${e.message}");
          }
        },

        codeSent: (String verificationId, int? resendToken) {
          if (!mounted) return;
          stopLoading();

          setState(() {
            _verificationId = verificationId;
            _otpSent = true;
            _otpVerified = false;
            otpError = null;
          });

          otpController.clear();
          _startResendCooldown();

          _goToPage(1);
        },

        codeAutoRetrievalTimeout: (String verificationId) {
          if (!mounted) return;
          stopLoading();
          _verificationId = verificationId;

          if (kDebugMode) {
            print("⏳ codeAutoRetrievalTimeout: $verificationId");
          }
        },
      );
    } catch (e) {
      if (!mounted) return;
      stopLoading();
      setState(() => otpError = "Error enviando OTP. Intenta nuevamente.");

      if (kDebugMode) {
        print("❌ Exception verifyPhoneNumber: $e");
      }
    }
  }

  Timer? _deviceBlockTimer;
  int _deviceBlockSeconds = 0;
  static const int _deviceBlockCooldown = 120; // 2 min (ajústalo)
  bool get _deviceBlocked => _deviceBlockSeconds > 0;

  void _startDeviceBlockCooldown() {
    _deviceBlockTimer?.cancel();
    setState(() => _deviceBlockSeconds = _deviceBlockCooldown);

    _deviceBlockTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_deviceBlockSeconds <= 1) {
        t.cancel();
        setState(() => _deviceBlockSeconds = 0);
      } else {
        setState(() => _deviceBlockSeconds--);
      }
    });
  }



  Future<void> _verifyOtp() async {
    if (_verifyingOtp) return;

    setState(() => otpError = null);

    final code = otpController.text.trim();
    if (code.length != 6) {
      setState(() => otpError = "Ingresa el código de 6 dígitos.");
      return;
    }

    if (_verificationId == null) {
      setState(() => otpError = "Primero debes solicitar el código.");
      return;
    }

    setState(() => _verifyingOtp = true);

    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: code,
      );

      final userCred = await FirebaseAuth.instance.signInWithCredential(credential);
      final user = userCred.user;
      if (!mounted) return;

      if (user == null) {
        setState(() {
          otpError = "No se pudo verificar el código.";
          _otpVerified = false;
        });
        return;
      }

      // ✅ Match: el cel verificado debe ser el mismo que el input
      final cel10 = _normalizeCel10(celularController.text);
      final authDigits = (user.phoneNumber ?? '').replaceAll(RegExp(r'\D'), '');
      if (authDigits.isNotEmpty && !authDigits.endsWith(cel10)) {
        setState(() {
          otpError = "El número verificado no coincide con el ingresado.";
          _otpVerified = false;
        });
        return;
      }

      // ✅ OTP ok
      setState(() {
        _otpVerified = true;
        _otpCode = code;
        otpError = null;
      });

      // ✅ Si ya tiene doc -> salir de register
      final redirected = await _redirectIfAlreadyRegistered(user);
      if (redirected) return;

      // ✅ Ir a nombres
      await Future.delayed(const Duration(milliseconds: 180));
      if (!mounted) return;
      await _goToPage(2);

    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      setState(() {
        if (e.code == 'invalid-verification-code') {
          otpError = "Código incorrecto. Intenta de nuevo.";
        } else if (e.code == 'session-expired') {
          otpError = "El código expiró. Solicita uno nuevo.";
        } else if (e.code == 'too-many-requests') {
          otpError = "Demasiados intentos. Espera un momento e intenta de nuevo.";
        } else {
          otpError = e.message ?? "No se pudo verificar el código.";
        }
        _otpVerified = false;
      });

    } catch (_) {
      if (!mounted) return;
      setState(() {
        otpError = "No se pudo verificar el código. Intenta de nuevo.";
        _otpVerified = false;
      });
    } finally {
      if (mounted) setState(() => _verifyingOtp = false);
    }
  }

  Widget _buildPhoneStartPage() {
    return _paginaRegistro(
      titulo: 'Crea tu cuenta',
      descripcion:
      'Ingresa tu número de celular. '
          'Te enviaremos un código por mensaje de texto '
          'para verificarlo.',

      children: [
        TextField(
          controller: celularController,
          focusNode: _celularFocusNode,
          enabled: !_sendingOtp,
          onChanged: (value) => celular = value,
          keyboardType: TextInputType.phone,

          decoration: _decoracionRegistro(
            etiqueta: 'Número de celular',
            sugerencia: 'Ingresa tu número',
            error: celularError,
            icono: Icons.phone_outlined,
          ),
        ),

        const SizedBox(height: 18),

        _botonRegistro(
          texto: _deviceBlocked
              ? 'Espera ${_deviceBlockSeconds}s'
              : 'Solicitar código',

          cargando: _sendingOtp,

          onPressed: _sendingOtp || _deviceBlocked
              ? null
              : () async {
            FocusScope.of(context).unfocus();
            await _sendOtp();
          },
        ),

        if (otpError != null)
          _mensajeErrorRegistro(otpError!),
      ],
    );
  }

  Future<bool> _redirectIfAlreadyRegistered(User user) async {
    try {
      final existing = await _clientProvider.getById(user.uid);

      if (!mounted) return true;

      if (existing != null) {
        setState(() => _alreadyRegistered = true);

        Snackbar.showSnackbar(
          key.currentContext!,
          'Ya tienes cuenta. Ingresando...',
        );

        _authProvider.checkIfUserIsLogged(context);
        return true;
      }

      setState(() => _alreadyRegistered = false);
      return false;
    } catch (_) {
      // Si falla Firestore por red, mejor NO dejarlo avanzar
      if (!mounted) return true;
      setState(() {
        _alreadyRegistered = false;
        otpError = "No pudimos validar tu registro. Revisa tu conexión e intenta de nuevo.";
      });
      return true;
    }
  }

  // =========================
  // Navegación
  // =========================
  Future<void> _goToPage(int page) async {
    if (!mounted) return;

    // 1) suelta teclado/foco antes de cambiar
    FocusScope.of(context).unfocus();

    setState(() => _currentPage = page);

    // 2) espera a que termine la animación del PageView
    await _pageController.animateToPage(
      page,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeInOut,
    );

    // 3) deja que el frame se asiente y luego pide foco
    await Future.delayed(const Duration(milliseconds: 80));
    if (!mounted) return;
    _handleFocusForPage(page);
  }

  void _nextPage() async {
    setState(() {
      nameError = null;
      apellidosError = null;
      celularError = null;
      otpError = null;
      answerError = null;
      questionError = null;
    });

    // 0: celular -> enviar otp
    if (_currentPage == 0) {
      await _sendOtp();
      return;
    }

    // 1: otp -> verificar
    if (_currentPage == 1) {
      await _verifyOtp();
      return;
    }

    // 2: nombres
    if (_currentPage == 2) {
      if ((name ?? "").trim().isEmpty) {
        setState(() => nameError = "Por favor ingresa tu nombre.");
        return;
      }

      if (!_isValidName(name!)) {
        setState(() => nameError = "Solo se permiten letras.");
        return;
      }
      // 🛠️ Dejamos que _goToPage se encargue de todo limpiamente (sin duplicar llamadas de foco)
      await _goToPage(3);
      return;
    }

    // 3: apellidos
    if (_currentPage == 3) {
      if ((apellidos ?? "").trim().isEmpty) {
        setState(() => apellidosError = "Por favor ingresa tus apellidos.");
        return;
      }

      if (!_isValidName(apellidos!)) {
        setState(() => apellidosError = "Solo se permiten letras.");
        return;
      }
      await _goToPage(4);
      return;
    }

    // 4: código de referido
    if (_currentPage == 4) {
      await _goToPage(5);
      return;
    }

    // 5: pregunta/resp -> registrar
    if (_currentPage == 5) {
      if (selectedQuestion == null) {
        setState(() => questionError = "Debes seleccionar una pregunta.");
        return;
      }
      if ((answer ?? "").trim().isEmpty) {
        setState(() => answerError = "Debes escribir tu respuesta.");
        return;
      }
      _register();
      return;
    }
  }

  void _previousPage() {
    if (_currentPage <= 0) return;
    _goToPage(_currentPage - 1);
  }

  void _handleFocusForPage(int page) {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;

      FocusNode? node;
      switch (page) {
        case 0:
          node = _celularFocusNode;
          break;
        case 1:
          node = _otpFocusNode;
          break;
        case 2:
          node = _nameFocusNode;
          break;
        case 3:
          node = _apellidosFocusNode;
          break;
        default:
          node = null;
      }

      if (node == null) return;

      // truco: unfocus -> pequeño delay -> focus -> show
      FocusScope.of(context).unfocus();
      await Future.delayed(const Duration(milliseconds: 40));
      if (!mounted) return;

      FocusScope.of(context).requestFocus(node);
      await Future.delayed(const Duration(milliseconds: 20));
      if (!mounted) return;

      SystemChannels.textInput.invokeMethod('TextInput.show');
    });
  }

  // =========================
  // Registro final (Firestore)
  // =========================
  void _register() async {
    // Validaciones visuales finales
    setState(() {
      questionError = null;
      answerError = null;

      if (selectedQuestion == null) questionError = "Debes seleccionar una pregunta.";
      if ((answer ?? "").trim().isEmpty) answerError = "Debes escribir tu respuesta.";
    });

    if (questionError != null || answerError != null) return;

    if (_isLoading) return;
    setState(() => _isLoading = true);

    Future<void> _stopLoading() async {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }

    try {
      // 1) Debe estar verificado OTP y existir sesión
      final user = FirebaseAuth.instance.currentUser;
      if (!_otpVerified || user == null) {
        await _stopLoading();
        Snackbar.showSnackbar(key.currentContext!, 'Primero verifica tu número con OTP.');
        return;
      }

      // 2) Celular limpio (10 dígitos)
      final cel10 = _normalizeCel10(celularController.text);
      if (cel10.length != 10) {
        await _stopLoading();
        Snackbar.showSnackbar(key.currentContext!, 'Número inválido. Debe tener 10 dígitos.');
        return;
      }

      // 3) Re-validación con Cloud Function (seguridad extra)
      try {
        await checkPhoneRoleBeforeOtp(
          cel10: cel10,
          targetRole: "client",
          action: "signup",
        );
      } catch (e) {
        await _stopLoading();
        final msg = e.toString().replaceFirst('Exception: ', '');
        Snackbar.showSnackbar(
          key.currentContext!,
          msg.isNotEmpty ? msg : 'No puedes registrarte con este número.',
        );
        return;
      }

      // 4) Confirmar que el phone del Auth coincide con el input (anti-cambio)
      final authDigits = (user.phoneNumber ?? '').replaceAll(RegExp(r'\D'), '');
      if (authDigits.isNotEmpty && !authDigits.endsWith(cel10)) {
        await _stopLoading();
        Snackbar.showSnackbar(
          key.currentContext!,
          'El número verificado no coincide con el que ingresaste.',
        );
        return;
      }

      final uid = user.uid;

      // 5) Si ya existe doc por UID => entrar
      final existingByUid = await _clientProvider.getById(uid);

      String? token;

      try {

        final apnsToken =
            await FirebaseMessaging.instance.getAPNSToken();

        print("🍏 APNS TOKEN: $apnsToken");

        token =
            await FirebaseMessaging.instance.getToken();

        print("🔥 FCM TOKEN: $token");

      } catch (e) {

        print("⚠️ Error obteniendo token FCM: $e");

        token = "";

      }
      
      if (existingByUid != null) {
        await _stopLoading();
        Snackbar.showSnackbar(key.currentContext!, 'Ya tienes cuenta. Ingresando...');
        if (context.mounted) _authProvider.checkIfUserIsLogged(context);
        return;
      }

      // 6) Anti-duplicado por celular (por si crean otro UID con el mismo número)
      final existsByCel = await _clientProvider.existsByCelular(cel10);
      if (existsByCel) {
        await _stopLoading();
        Snackbar.showSnackbar(
          key.currentContext!,
          'Este número ya está registrado. Inicia sesión o recupera tu cuenta.',
        );
        return;
      }

      // 🎯 GENERACIÓN DEL CÓDIGO UTILIZANDO TU LÓGICA DE CONDUCTORES
      String miCodigoUnico = generarCodigoNuevo(name ?? "MTX");

      // =====================================================================
      // 🔍 1. CONVERSIÓN ULTRA-EFICIENTE: DE CÓDIGO DE TEXTO A ID REAL DEL DUEÑO
      // =====================================================================
      String idDelDuenoDelCodigo = "";

      if (codigoReferido != null && codigoReferido!.trim().isNotEmpty) {
        try {
          // Buscamos directo el documento por su nombre (ID de documento es el código ingresado)
          final docCodigoSnap = await FirebaseFirestore.instance
              .collection('ReferralCodes')
              .doc(codigoReferido!.trim().toUpperCase())
              .get();

          if (docCodigoSnap.exists) {
            final dataCodigo = docCodigoSnap.data() as Map<String, dynamic>;
            idDelDuenoDelCodigo = dataCodigo['ownerUid'] ?? "";
          }
        } catch (e) {
          if (kDebugMode) print("⚠️ Error al consultar el código en ReferralCodes: $e");
        }
      }
      // =====================================================================

      // 7) Crear doc Client
      final client = Client(
        id: uid,
        nombres: (name ?? "").trim(),
        apellidos: (apellidos ?? "").trim(),
        celular: cel10,
        genero: "",

        bono: 0,
        calificacion: 0,
        viajes: 0,

        rol: "regular",
        fechaRegistro: DateHelpers.getStartDate(),
        token: token ?? "",
        status: "registrado",

        isTraveling: false,
        cancelaciones: 0,
        suspendido: false,

        palabraClave: (answer ?? "").trim(),
        preguntaPalabraClave: (selectedQuestion ?? "").trim(),

        fotoPerfilUrl: "",
        fotoPerfilEstado: "",

        cedulaFrontalUrl: "",
        cedulaFrontalEstado: "",

        cedulaReversoUrl: "",
        cedulaReversoEstado: "",

        nombreEstado: "",

        idInvitadoPor: idDelDuenoDelCodigo, // Guardamos el UID real del dueño si existía
        viajeReferidoContabilizado: false,
        referidosControl: {
          "conductoresEfectivos": 0,
          "conductoresRegistrados": 0,
          "usuariosEfectivos": 0,
          "usuariosRegistrados": 0,
        },

        codigoReferidoPropio: miCodigoUnico,
      );

      // 💾 Guardamos el documento del cliente en su colección nativa de MetaX
      await _clientProvider.create(client);

      // =====================================================================
      // 🚀 2. MOTOR EN VIVO: INCREMENTAR CONTADOR Y REGISTRAR NUEVO CÓDIGO PROPIO
      // =====================================================================
      try {
        // A. Si fue invitado por alguien, incrementamos el contador de registrados en su perfil
        if (idDelDuenoDelCodigo.isNotEmpty) {
          final duenoDriverRef = FirebaseFirestore.instance.collection('Drivers').doc(idDelDuenoDelCodigo);
          final duenoDriverSnap = await duenoDriverRef.get();

          if (duenoDriverSnap.exists) {
            await duenoDriverRef.update({
              "referidosControl.usuariosRegistrados": FieldValue.increment(1),
            });
          } else {
            final duenoUserRef = FirebaseFirestore.instance.collection('Users').doc(idDelDuenoDelCodigo);
            await duenoUserRef.update({
              "referidosControl.usuariosRegistrados": FieldValue.increment(1),
            });
          }
        }

        // B. REGISTRAMOS EL NUEVO CÓDIGO PROPIO DEL PASAJERO EN EL ÍNDICE 'ReferralCodes'
        // Tal cual como se ve en tu imagen de Cloud Firestore
        await FirebaseFirestore.instance
            .collection('ReferralCodes')
            .doc(miCodigoUnico)
            .set({
          'createdAt': FieldValue.serverTimestamp(), // Se guarda la fecha del servidor en vivo
          'ownerUid': uid,                          // El ID único del pasajero nuevo
          'type': 'client',                         // Tipo de código: client
        });

        if (kDebugMode) print("🎯 Código propio registrado en ReferralCodes e incremento completado.");
      } catch (e) {
        if (kDebugMode) print("⚠️ Error en los procesos post-registro de referidos: $e");
      }
      // =====================================================================

      await _stopLoading();

      // 8) Continuar al flujo de fotos
      _goTakeFotoPerfil();

    } catch (e) {
      await _stopLoading();
      if (kDebugMode) print('❌ Error durante el registro OTP: $e');
      Snackbar.showSnackbar(key.currentContext!, 'Ocurrió un error durante el registro.');
    }
  }

  void _goTakeFotoPerfil() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const TakeFotoPerfil()),
    );
  }

  Future alertSinInternet() {
    return showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text(
            'Sin Internet',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
          ),
          content: const Text('Por favor, verifica tu conexión e inténtalo nuevamente.'),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Aceptar'),
            ),
          ],
        );
      },
    );
  }

  // =========================
  // UI
  // =========================
  @override
  Widget build(BuildContext context) {
    final ocupado = _isLoading || _sendingOtp || _verifyingOtp;

    final ocultarSiguiente =
        _currentPage == 0 || _currentPage == 1;

    return Scaffold(
      key: key,
      backgroundColor: const Color(0xFFF4F5F7),

      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        toolbarHeight: 70,
        automaticallyImplyLeading: false,

        leading: IconButton(
          onPressed: ocupado
              ? null
              : () {
            if (_currentPage == 0) {
              Navigator.pop(context);
            } else {
              _previousPage();
            }
          },
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: negro,
          ),
        ),

        title: const Text(
          'Registro',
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
            ),
          ),
        ],
      ),

      body: SafeArea(
        top: false,
        child: AbsorbPointer(
          absorbing: _isLoading,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  20, 20, 20, 0,
                ),
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Paso ${_currentPage + 1} de $_totalPages',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Colors.black54,
                      ),
                    ),

                    const SizedBox(height: 10),

                    Row(
                      children: List.generate(
                        _totalPages,
                            (index) => Expanded(
                          child: Container(
                            height: 5,
                            margin: EdgeInsets.only(
                              right: index == _totalPages - 1
                                  ? 0
                                  : 5,
                            ),
                            decoration: BoxDecoration(
                              color: index <= _currentPage
                                  ? const Color(0xFFF5C518)
                                  : const Color(0xFFDADDE1),
                              borderRadius:
                              BorderRadius.circular(5),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: PageView(
                  controller: _pageController,
                  physics:
                  const NeverScrollableScrollPhysics(),
                  children: [
                    _buildPhoneStartPage(),
                    _buildOtpPage(),
                    _buildNamePage(),
                    _buildApellidosPage(),
                    _buildReferidoPage(),
                    _buildPalabraClave(),
                  ],
                ),
              ),

              if (!ocultarSiguiente)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    20, 8, 20, 16,
                  ),
                  child: _botonRegistro(
                    texto: _currentPage == 5
                        ? 'Crear mi cuenta'
                        : 'Continuar',
                    cargando: _isLoading,
                    onPressed: ocupado ? null : _nextPage,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _paginaRegistro({
    required String titulo,
    required String descripcion,
    required List<Widget> children,
  }) {
    return SingleChildScrollView(
      keyboardDismissBehavior:
      ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(
        20, 24, 20, 24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            titulo,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.7,
              height: 1.2,
              color: negro,
            ),
          ),

          const SizedBox(height: 10),

          Text(
            descripcion,
            style: const TextStyle(
              fontSize: 14,
              height: 1.5,
              color: Colors.black54,
            ),
          ),

          const SizedBox(height: 24),

          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _decoracionRegistro({
    required String etiqueta,
    String? error,
    String? sugerencia,
    IconData? icono,
  }) {
    return InputDecoration(
      labelText: etiqueta,
      hintText: sugerencia,
      errorText: error,
      errorMaxLines: 3,
      filled: true,
      fillColor: const Color(0xFFF4F5F7),

      prefixIcon: icono == null
          ? null
          : Icon(icono, color: Colors.black54),

      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 18,
      ),

      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),

      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: Color(0xFFF5C518),
          width: 1.5,
        ),
      ),
    );
  }

  Widget _botonRegistro({
    required String texto,
    required VoidCallback? onPressed,
    bool cargando = false,
  }) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: cargando ? null : onPressed,

        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFF5C518),
          foregroundColor: negro,
          disabledBackgroundColor:
          const Color(0xFFE4E6E9),
          disabledForegroundColor: Colors.black45,
          elevation: 0,
          minimumSize: const Size(0, 54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),

        child: cargando
            ? const SizedBox(
          height: 22,
          width: 22,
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

  Widget _mensajeErrorRegistro(String mensaje) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1F1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        mensaje,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Color(0xFFB83B3B),
        ),
      ),
    );
  }

  Widget _buildNamePage() {
    return _paginaRegistro(
      titulo: '¿Cómo te llamas?',
      descripcion:
      'Escribe tus nombres, sin incluir los apellidos.',

      children: [
        TextField(
          controller: nameController,
          focusNode: _nameFocusNode,
          onChanged: (value) => name = value,
          textCapitalization: TextCapitalization.words,

          decoration: _decoracionRegistro(
            etiqueta: 'Nombres',
            error: nameError,
            icono: Icons.person_outline_rounded,
          ),
        ),
      ],
    );
  }

  Widget _buildApellidosPage() {
    return _paginaRegistro(
      titulo: '¿Cuáles son tus apellidos?',
      descripcion: 'Completa tus datos personales.',

      children: [
        TextField(
          controller: apellidosController,
          focusNode: _apellidosFocusNode,
          onChanged: (value) => apellidos = value,
          textCapitalization: TextCapitalization.words,

          decoration: _decoracionRegistro(
            etiqueta: 'Apellidos',
            error: apellidosError,
            icono: Icons.person_outline_rounded,
          ),
        ),
      ],
    );
  }


  // Página OTP
  Widget _buildOtpPage() {
    final ocupado = _sendingOtp || _verifyingOtp;

    final canResend =
        !ocupado &&
            !_deviceBlocked &&
            _resendSeconds == 0;

    return _paginaRegistro(
      titulo: 'Verifica tu número',

      descripcion:
      'Ingresa el código de 6 dígitos que enviamos '
          'al ${_maskNumber(celularController.text)}.',

      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final ancho =
            ((constraints.maxWidth - 24) / 6)
                .clamp(20.0, 48.0)
                .toDouble();

            return PinCodeTextField(
              appContext: context,
              controller: otpController,
              focusNode: _otpFocusNode,
              autoFocus: false,
              length: 6,
              keyboardType: TextInputType.number,
              autoDisposeControllers: false,
              enableActiveFill: true,
              animationType: AnimationType.fade,
              animationDuration:
              const Duration(milliseconds: 180),
              cursorColor: negro,
              enabled: !ocupado,

              textStyle: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: negro,
              ),

              pinTheme: PinTheme(
                shape: PinCodeFieldShape.box,
                borderRadius: BorderRadius.circular(12),
                fieldHeight: 54,
                fieldWidth: ancho,
                activeColor: const Color(0xFFF5C518),
                selectedColor: const Color(0xFFF5C518),
                inactiveColor: const Color(0xFFDADDE1),
                activeFillColor: Colors.white,
                selectedFillColor: Colors.white,
                inactiveFillColor:
                const Color(0xFFF4F5F7),
                borderWidth: 1.2,
              ),

              onChanged: (value) {
                setState(() {
                  _otpCode = value;
                  otpError = null;
                  _otpVerified = false;
                });
              },

              onCompleted: (_) async {
                await _verifyOtp();
              },
            );
          },
        ),

        if (otpError != null && !_verifyingOtp)
          _mensajeErrorRegistro(otpError!),

        const SizedBox(height: 12),

        _botonRegistro(
          texto: 'Verificar código',
          cargando: _verifyingOtp,
          onPressed: !ocupado && _isOtpComplete
              ? _verifyOtp
              : null,
        ),

        const SizedBox(height: 10),

        TextButton(
          onPressed: canResend ? _sendOtp : null,

          child: Text(
            _deviceBlocked
                ? 'Espera ${_deviceBlockSeconds}s'
                : _sendingOtp
                ? 'Enviando código...'
                : _resendSeconds > 0
                ? 'Reenviar en ${_resendSeconds}s'
                : 'Reenviar código',

            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: canResend
                  ? negro
                  : Colors.black38,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildReferidoPage() {
    return _paginaRegistro(
      titulo: '¿Alguien te invitó?',

      descripcion:
      'Si alguien te recomendó Meta X, '
          'ingresa su código de referido.',

      children: [
        TextField(
          controller: referidoController,

          onChanged: (value) =>
          codigoReferido = value.trim().toUpperCase(),

          textCapitalization:
          TextCapitalization.characters,

          decoration: _decoracionRegistro(
            etiqueta: 'Código de referido',
            sugerencia: 'Ej. METAX77',
            icono: Icons.card_giftcard_rounded,
          ),
        ),

        const SizedBox(height: 16),

        const Text(
          'Este paso es opcional. Puedes continuar '
              'si no tienes un código.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            height: 1.4,
            color: Colors.black54,
          ),
        ),
      ],
    );
  }

  // Tu página de pregunta/clave (sin cambios grandes)
  Widget _buildPalabraClave() {
    return _paginaRegistro(
      titulo: 'Protege tu cuenta',

      descripcion:
      'Selecciona una pregunta de seguridad '
          'y escribe una respuesta que puedas recordar.',

      children: [
        const Text(
          'Pregunta de seguridad',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: negro,
          ),
        ),

        const SizedBox(height: 10),

        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 6,
          ),

          decoration: BoxDecoration(
            color: const Color(0xFFF4F5F7),
            borderRadius: BorderRadius.circular(14),
            border: questionError != null
                ? Border.all(color: Colors.red)
                : null,
          ),

          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: selectedQuestion,

              hint: const Text(
                'Selecciona una pregunta',
                style: TextStyle(fontSize: 14),
              ),

              items: questions.map((value) {
                return DropdownMenuItem<String>(
                  value: value,
                  child: Text(
                    value,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14),
                  ),
                );
              }).toList(),

              onChanged: (value) {
                setState(() {
                  selectedQuestion = value;
                  questionError = null;
                });
              },
            ),
          ),
        ),

        if (questionError != null)
          _mensajeErrorRegistro(questionError!),

        const SizedBox(height: 18),

        TextField(
          controller: answerController,
          onChanged: (value) => answer = value,

          decoration: _decoracionRegistro(
            etiqueta: 'Tu respuesta',
            error: answerError,
            icono: Icons.lock_outline_rounded,
          ),
        ),
      ],
    );
  }

  // 🎯 LÓGICA ULTRA-LIMPIA Y PERMANENTE PARA GENERAR CÓDIGO SIN NECESIDAD DE IMPORTS EXTRA
  String generarCodigoNuevo(String nombre) {
    String limpio = nombre.trim().toUpperCase().replaceAll(RegExp(r'[^A-Z]'), '');
    String prefijo = limpio.length >= 3 ? limpio.substring(0, 3) : limpio.padRight(3, 'X');

    // Usamos el tiempo del sistema en microsegundos para extraer 3 dígitos exactos estables (100 a 999)
    int microsegundos = DateTime.now().microsecondsSinceEpoch;
    int sufijoAleatorio = 100 + (microsegundos % 900);

    return '$prefijo$sufijoAleatorio';
  }
}