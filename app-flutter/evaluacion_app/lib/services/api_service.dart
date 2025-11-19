import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';
import 'package:evaluacion_app/models/denuncia.dart';

class ApiService {
  final String baseUrl;
  final String endpoint = '/api/denuncias';

  ApiService({required this.baseUrl});

  // --- OBTENER LISTA DE DENUNCIAS (GET) ---
  Future<List<Denuncia>> getDenuncias() async {
    final url = Uri.parse('$baseUrl$endpoint');

    try {
      final response = await http.get(url);

      if (response.statusCode == 200) {
        // La API retorna una lista de diccionarios JSON
        List<dynamic> data = json.decode(response.body);
        return data.map((json) => Denuncia.fromJson(json)).toList();
      } else {
        throw Exception(
          'Fallo al cargar denuncias: Status ${response.statusCode}',
        );
      }
    } on SocketException {
      throw Exception('Error de conexión. Asegúrate que Ngrok esté activo.');
    } catch (e) {
      throw Exception('Error desconocido al obtener denuncias: $e');
    }
  }

  // --- OBTENER DETALLE DE DENUNCIA (GET /<id>) ---
  Future<Denuncia> getDenunciaDetail(int id) async {
    final url = Uri.parse('$baseUrl$endpoint/$id');

    try {
      final response = await http.get(url);

      if (response.statusCode == 200) {
        return Denuncia.fromJson(json.decode(response.body));
      } else if (response.statusCode == 404) {
        throw Exception('Denuncia con ID $id no encontrada.');
      } else {
        throw Exception(
          'Fallo al cargar detalle: Status ${response.statusCode}',
        );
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
    required String imagePath,
    required Position ubicacion,
  }) async {
    final url = Uri.parse('$baseUrl$endpoint');

    // 1. Crear la solicitud multipart
    var request = http.MultipartRequest('POST', url);

    // 2. Agregar los campos de texto
    request.fields['correo'] = correo;
    request.fields['descripcion'] = descripcion;
    request.fields['ubicacion_lat'] = ubicacion.latitude.toString();
    request.fields['ubicacion_lng'] = ubicacion.longitude.toString();

    // 3. Agregar el archivo de imagen
    var file = await http.MultipartFile.fromPath(
      'foto', // ¡Debe coincidir con el nombre esperado en Flask!
      imagePath,
    );
    request.files.add(file);

    // 4. Enviar la solicitud
    try {
      var response = await request.send();

      if (response.statusCode == 201) {
        // Éxito. Flask debe retornar 201 Created.
        final responseBody = await response.stream.bytesToString();
        print('Denuncia enviada. Respuesta: $responseBody');
      } else if (response.statusCode == 400) {
        final responseBody = await response.stream.bytesToString();
        Map<String, dynamic> errorJson = json.decode(responseBody);
        throw Exception(
          'Error de validación del servidor: ${errorJson['error']}',
        );
      } else {
        throw Exception(
          'Fallo al crear denuncia: Status ${response.statusCode}',
        );
      }
    } on SocketException {
      throw Exception('Error de conexión. Verifica la Base URL y Ngrok.');
    } catch (e) {
      rethrow; // Re-lanza cualquier otra excepción
    }
  }
}
