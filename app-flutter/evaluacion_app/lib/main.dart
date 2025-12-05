import 'package:flutter/foundation.dart' show kIsWeb; // Para detectar Web
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:screen_protector/screen_protector.dart';
import 'dart:io'; // Para chequear plataforma

import 'package:evaluacion_app/services/api_service.dart';
import 'package:evaluacion_app/services/auth_service.dart';
import 'package:evaluacion_app/pages/denuncia_form_page.dart';
import 'package:evaluacion_app/pages/denuncia_list_page.dart';
import 'package:evaluacion_app/pages/denuncia_detail_page.dart';
import 'package:evaluacion_app/pages/login_page.dart';

// --- CONFIGURACIÓN GLOBAL ---
const String kBaseUrl = 'https://uncompressible-unconsolably-nedra.ngrok-free.dev';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // --- PRIVACIDAD VISUAL: Se maneja en _DenunciaAppState ---

  final authService = AuthService(baseUrl: kBaseUrl);
  final apiService = ApiService(baseUrl: kBaseUrl, authService: authService);

  // Verificar si hay sesión activa
  final token = await authService.getToken();
  final initialRoute = token != null ? '/home' : '/login';

  runApp(
    MultiProvider(
      providers: [
        Provider<AuthService>(create: (_) => authService),
        Provider<ApiService>(create: (_) => apiService),
      ],
      child: DenunciaApp(initialRoute: initialRoute),
    ),
  );
}

class DenunciaApp extends StatefulWidget {
  final String initialRoute;
  const DenunciaApp({super.key, required this.initialRoute});

  @override
  State<DenunciaApp> createState() => _DenunciaAppState();
}

class _DenunciaAppState extends State<DenunciaApp> {
  @override
  void initState() {
    super.initState();
    _initSecurity();
  }

  Future<void> _initSecurity() async {
    // Solo ejecutar en Android nativo (no Web)
    if (!kIsWeb && Platform.isAndroid) {
      try {
        // Activa FLAG_SECURE a nivel de ventana
        await ScreenProtector.preventScreenshotOn();
        print("🔒 SEGURIDAD: Bloqueo de capturas ACTIVADO correctamente.");
      } catch (e) {
        print("❌ SEGURIDAD ERROR: No se pudo activar el bloqueo: $e");
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DUOC Denuncias Aseo/Riesgo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFC80A2E), // Color corporativo DUOC
          foregroundColor: Colors.white,
          elevation: 0,
        ),
      ),
      initialRoute: widget.initialRoute,
      routes: {
        '/login': (context) => const LoginPage(),
        '/home': (context) => const DenunciaListPage(),
        '/new': (context) => const DenunciaFormPage(),
        '/detail': (context) => const DenunciaDetailPage(),
      },
    );
  }
}
