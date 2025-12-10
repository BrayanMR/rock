import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:rock/firebase_options.dart';
import 'package:rock/auth/splashScreen/splashScreen.dart';
import 'package:google_fonts/google_fonts.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized(); // Asegúrate de inicializar los bindings de Flutter antes de Firebase

  // Configurar error handler global
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    // Log del error
    print('🔴 Flutter Error: ${details.exception}');
    print('Stack: ${details.stack}');
  };

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  ); // Inicializa Firebase con las opciones predeterminadas
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner:
          false, // Cambia a false para eliminar la etiqueta de depuración
      title: 'inicio sesion',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color.fromARGB(255, 58, 183, 106),
        ),
        textTheme: GoogleFonts.poppinsTextTheme(),
        useMaterial3: true,
      ),
      home: const SplashScreen(),
    );
  }
}
