import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
// ¡IMPORTACIONES CORREGIDAS! Usando 'evaluacion_app' y sin espacios
import 'package:evaluacion_app/models/denuncia.dart';
import 'package:evaluacion_app/services/api_service.dart';
import 'package:evaluacion_app/pages/denuncia_form_page.dart';
import 'package:evaluacion_app/pages/denuncia_list_page.dart';
import 'package:evaluacion_app/pages/denuncia_detail_page.dart';

// --- CONFIGURACIÓN GLOBAL ---
// ¡IMPORTANTE! Reemplaza esto con la URL HTTPS de Ngrok
const String kBaseUrl = 'https://SU_URL_DE_NGROK.ngrok-free.app';

void main() {
  // Inicializa el servicio API con la URL base
  final apiService = ApiService(baseUrl: kBaseUrl);

  runApp(
    Provider<ApiService>(create: (_) => apiService, child: const DenunciaApp()),
  );
}

class DenunciaApp extends StatelessWidget {
  const DenunciaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DUOC Denuncias Aseo/Riesgo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(
            0xFFC80A2E,
          ), // Color corporativo DUOC (ejemplo)
          foregroundColor: Colors.white,
          elevation: 0,
        ),
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => const DenunciaListPage(), // Pantalla 2: Listado
        '/new': (context) =>
            const DenunciaFormPage(), // Pantalla 1: Nueva Denuncia
        '/detail': (context) =>
            const DenunciaDetailPage(), // Pantalla 3: Detalle
      },
    );
  }
}
