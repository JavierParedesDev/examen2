import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:evaluacion_app/models/denuncia.dart';
import 'package:evaluacion_app/services/auth_service.dart';

class ApiService {
  final String baseUrl;
  final AuthService authService;

  ApiService({required this.baseUrl, required this.authService});

  Future<Map<String, String>> _getHeaders({bool isJson = false}) async {
    final token = await authService.getToken();
    final headers = {
      'ngrok-skip-browser-warning': 'true',
    };
    if (isJson) {
      headers['Content-Type'] = 'application/json';
    }
    if (token != null) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  // --- OBTENER LISTA DE DENUNCIAS (GET) ---
  Future<List<Denuncia>> getDenuncias() async {
    final url = Uri.parse('$baseUrl/api/denuncias');

    try {
      final response = await http.get(url, headers: await _getHeaders(isJson: true));

      if (response.statusCode == 200) {
        List<dynamic> data = json.decode(response.body);
        return data.map((json) => Denuncia.fromJson(json)).toList();
      } else if (response.statusCode == 401) {
        throw Exception('No autorizado. Por favor inicie sesión nuevamente.');
      } else {
        throw Exception('Fallo al cargar denuncias: Status ${response.statusCode}');
      }
    } on SocketException {
      throw Exception('Error de conexión. Asegúrate que Ngrok esté activo.');
    } catch (e) {
      throw Exception('Error desconocido al obtener denuncias: $e');
    }
  }

  // --- OBTENER DETALLE DE DENUNCIA (GET /<id>) ---
  Future<Denuncia> getDenunciaDetail(int id) async {
    final url = Uri.parse('$baseUrl/api/denuncias/$id');

    try {
      final response = await http.get(url, headers: await _getHeaders(isJson: true));

      if (response.statusCode == 200) {
        return Denuncia.fromJson(json.decode(response.body));
      } else if (response.statusCode == 404) {
        throw Exception('Denuncia con ID $id no encontrada.');
      } else if (response.statusCode == 401) {
        throw Exception('No autorizado.');
      } else {
        throw Exception('Fallo al cargar detalle: Status ${response.statusCode}');
      }
    } on SocketException {
      throw Exception('Error de conexión. Asegúrate que Ngrok esté activo.');
    } catch (e) {
      throw Exception('Error desconocido al obtener detalle: $e');
    }
  }

  // --- CREAR DENUNCIA CON IMAGEN (POST - multipart/form-data) ---
  Future<void> createDenuncia({
    required String correo,
    required String descripcion,
    required XFile imageFile,
    required Position ubicacion,
  }) async {
    final url = Uri.parse('$baseUrl/api/denuncias');

    var request = http.MultipartRequest('POST', url);
    
    // Agregar headers
    request.headers.addAll(await _getHeaders());

    request.fields['correo'] = correo;
    request.fields['descripcion'] = descripcion;
    request.fields['ubicacion_lat'] = ubicacion.latitude.toString();
    request.fields['ubicacion_lng'] = ubicacion.longitude.toString();

    var bytes = await imageFile.readAsBytes();
    var file = http.MultipartFile.fromBytes(
      'foto',
      bytes,
      filename: imageFile.name,
    );
    request.files.add(file);

    try {
      var response = await request.send();

      if (response.statusCode == 201) {
        final responseBody = await response.stream.bytesToString();
        print('Denuncia enviada. Respuesta: $responseBody');
      } else if (response.statusCode == 400) {
        final responseBody = await response.stream.bytesToString();
        Map<String, dynamic> errorJson = json.decode(responseBody);
        throw Exception('Error de validación del servidor: ${errorJson['error']}');
      } else if (response.statusCode == 401) {
        throw Exception('No autorizado.');
      } else {
        throw Exception('Fallo al crear denuncia: Status ${response.statusCode}');
      }
    } on SocketException {
      throw Exception('Error de conexión. Verifica la Base URL y Ngrok.');
    } catch (e) {
      rethrow;
    }
  }
}
