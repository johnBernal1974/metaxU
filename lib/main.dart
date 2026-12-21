
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'Pages/Login_page/login_page.dart';
import 'Pages/Porterias/HomePorteriaPage.dart';
import 'Pages/Porterias/contacto_porteria_page.dart';
import 'Pages/Porterias/historial_viajes_porteria_page.dart';
import 'Pages/Porterias/viajes_porteria_page.dart';
import 'Pages/Register_page/register_page.dart';
import 'Pages/Splash_page/splash.dart';
import 'Pages/TakeFotoCedula/upload_cedula_page.dart';
import 'Pages/TakeFotoPerfil/take_foto_perfil_page.dart';
import 'Pages/bloqueo_page/bloqueo_page.dart';
import 'Pages/compartir_aplicacion_page/View/compartir_aplicacion_page.dart';
import 'Pages/complete_security_page.dart';
import 'Pages/confirmar_otro_viaje/confirmar_otro_viaje.dart';
import 'Pages/contactanos_page/View/contactanos_page.dart';
import 'Pages/corregir_nombre_page/corregir_nombre_page.dart';
import 'Pages/detail_history_page/detail_history_page.dart';
import 'Pages/eliminar_Cuenta_page/eliminar_cuenta_page.dart';
import 'Pages/historial_viajes_page/View/historial_viajes_page.dart';
import 'Pages/map_client_page/map_client_page.dart';
import 'Pages/politicas_de_privacidad_page/View/politicas_de_privacidad.dart';
import 'Pages/profile_page/profile_page.dart';
import 'Pages/travel_calification_page/View/travel_calification_page.dart';
import 'Pages/travel_info_page/travel_info_page.dart';
import 'Pages/travel_map_page/View/travel_map_page.dart';
import 'Pages/verificacion_pendiente/verificacion_pendiente.dart';
import 'firebase_options.dart';
import 'src/colors/colors.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'dart:io';
import 'package:wakelock_plus/wakelock_plus.dart';

Future<void> main() async {
  // Asegura que Flutter esté inicializado antes de cargar otros recursos
  WidgetsFlutterBinding.ensureInitialized();

  // Establecer la orientación preferida
  await _setPreferredOrientations();

  // Configurar estilo de la barra de estado
  _setSystemUIOverlayStyle();

  // Inicializar Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // ✅ App Check: Debug en DEBUG, Play Integrity en RELEASE

  /*if(!Platform.isIOS){
    await FirebaseAppCheck.instance.activate(
    androidProvider: kDebugMode
        ? AndroidProvider.debug
        : AndroidProvider.playIntegrity,
  );
  }*/
  

  // Correr la aplicación
  runApp(const MyApp());
}

Future<void> _setPreferredOrientations() async {
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
}

void _setSystemUIOverlayStyle() {
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
  ));
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp>
    with WidgetsBindingObserver {

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    WakelockPlus.toggle(
      enable: WidgetsBinding.instance.lifecycleState ==
          AppLifecycleState.resumed,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    WakelockPlus.toggle(
      enable: state == AppLifecycleState.resumed,
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    WakelockPlus.disable();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: "Metax Cliente",

      builder: (context, child) {
        final mq = MediaQuery.of(context);

        // 🔥 Limita el escalado (igual que antes pero con API nueva)
        final scale = mq.textScaler.scale(1.0).clamp(1.0, 1.25);

        return MediaQuery(
          data: mq.copyWith(
            textScaler: TextScaler.linear(scale),
          ),
          child: child!,
        );
      },


      initialRoute: "splash"
          "",
      routes: {
        'splash': (BuildContext context) => const SplashPage(),
        'login': (BuildContext context) => const LoginPage(),
        'register': (BuildContext context) => const RegisterPage(),
        'take_foto_perfil': (BuildContext context) => const TakeFotoPerfil(),
        'map_client': (BuildContext context) => const MapClientPage(),
        'travel_info_page': (BuildContext context) => const ClientTravelInfoPage(),
        'travel_map_page': (BuildContext context) => const TravelMapPage(),
        'bloqueo_page': (BuildContext context) =>  const PaginaDeBloqueo(),
        'compartir_aplicacion': (BuildContext context) => const CompartirAplicacionpage(),
        'profile': (BuildContext context) => const ProfilePage(),
        'contactanos': (BuildContext context) => const ContactanosPage(),
        'politicas_de_privacidad': (BuildContext context) => const PoliticasDePrivacidadPage(),
        'historial_viajes': (BuildContext context) => const HistorialViajesPage(),
        'eliminar_cuenta': (BuildContext context) => const EliminarCuentaPage(),
        'travel_calification_page': (BuildContext context) => const TravelCalificationPage(),
        'detail_history_page': (BuildContext context) => const DetailHistoryPage(),
        'after_calification_page': (context) => const AfterCalificationPage(),
        'complete_security': (context) => const CompleteSecurityPage(),
        'upload_cedula': (context) => const UploadCedulaPage(),
        'verificacion_pendiente': (context) => const VerificacionPendientePage(),
        'corregir_nombre': (context) => const CorregirNombrePage(),

        //porterias
        'home_porteria': (context) => const HomePorteriaPage(),
        'viajes_porteria': (context) => ViajesPorteriaPage(),
        'historial_porteria': (context) => HistorialViajesPorteriaPage(),
        'contacto_porteria': (context) => const ContactoPorteriaPage(),


      },
      theme: ThemeData(
        scaffoldBackgroundColor: blancoCards,
      ),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('en', ''), // English, no country code
        Locale('es', ''), // Spanish, no country code
      ],
    );
  }
}
