import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb; 
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:evaluacion_app/services/api_service.dart';

class DenunciaFormPage extends StatefulWidget {
  const DenunciaFormPage({super.key});

  @override
  State<DenunciaFormPage> createState() => _DenunciaFormPageState();
}

class _DenunciaFormPageState extends State<DenunciaFormPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _correoController = TextEditingController();
  final TextEditingController _descripcionController = TextEditingController();

  XFile? _imageFile; // Cambiado de File a XFile para soporte Web
  Position? _currentPosition;
  bool _isLoading = false;

  // --- FUNCIÓN DE IMAGEN ---
  Future<void> _pickImage() async {
    final picker = ImagePicker();
    
    // Mostrar diálogo para elegir fuente
    final ImageSource? source = await showDialog<ImageSource>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Seleccionar Fuente'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(LucideIcons.camera),
              title: const Text('Cámara'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(LucideIcons.image),
              title: const Text('Galería'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );

    if (source != null) {
      final pickedFile = await picker.pickImage(source: source);
      if (pickedFile != null) {
        setState(() {
          _imageFile = pickedFile;
        });
      }
    }
  }

  // --- FUNCIÓN DE UBICACIÓN ---
  Future<void> _getCurrentLocation() async {
    setState(() {
      _isLoading = true;
    });
    try {
      // 1. Verificar si los servicios de ubicación están activos
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw Exception('Los servicios de ubicación están desactivados.');
      }

      // 2. Verificar permisos
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw Exception('Permisos de ubicación denegados.');
        }
      }
      if (permission == LocationPermission.deniedForever) {
        throw Exception(
          'Los permisos de ubicación están permanentemente denegados.',
        );
      }

      // 3. Obtener la ubicación actual
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      setState(() {
        _currentPosition = position;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al obtener ubicación: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      });
    }
  }

  // --- FUNCIÓN DE ENVÍO ---
  Future<void> _submitDenuncia() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_imageFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Debe adjuntar una foto.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_currentPosition == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Debe obtener la ubicación.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    final apiService = Provider.of<ApiService>(context, listen: false);

    try {
      await apiService.createDenuncia(
        correo: _correoController.text,
        descripcion: _descripcionController.text,
        imageFile: _imageFile!, // Pasamos el XFile completo
        ubicacion: _currentPosition!,
      );

      // Éxito:
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Denuncia enviada con éxito!'),
            backgroundColor: Colors.green,
          ),
        );
        // Navegar de vuelta al listado
        Navigator.pop(context, true);
      }
    } catch (e) {
      // Error:
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error al enviar denuncia: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nueva Denuncia DUOC')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // Correo
              TextFormField(
                controller: _correoController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Correo DUOC',
                  prefixIcon: Icon(LucideIcons.mail),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(10)),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Ingrese su correo.';
                  }
                  if (!value.contains('@')) {
                    return 'Formato de correo inválido.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // Descripción
              TextFormField(
                controller: _descripcionController,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Descripción del Problema',
                  prefixIcon: Icon(LucideIcons.clipboardList),
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(10)),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Ingrese una descripción del problema.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // Sección de Foto
              const Text(
                'Foto de Evidencia:',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              _imageFile == null
                  ? ElevatedButton.icon(
                      onPressed: _pickImage,
                      icon: const Icon(LucideIcons.camera),
                      label: const Text('Seleccionar Foto'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.all(12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    )
                  : Column(
                      children: [
                        Container(
                          height: 200,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: kIsWeb
                                ? Image.network(
                                    _imageFile!.path,
                                    fit: BoxFit.cover,
                                  ) // Web usa network con blob URL
                                : Image.file(
                                    File(_imageFile!.path),
                                    fit: BoxFit.cover,
                                  ), // Móvil usa File
                          ),
                        ),
                        TextButton(
                          onPressed: _pickImage,
                          child: const Text('Cambiar Foto'),
                        ),
                      ],
                    ),
              const SizedBox(height: 20),

              // Sección de Ubicación
              const Text(
                'Ubicación:',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              _currentPosition == null
                  ? ElevatedButton.icon(
                      onPressed: _getCurrentLocation,
                      icon: _isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(LucideIcons.mapPin),
                      label: Text(
                        _isLoading
                            ? 'Obteniendo Ubicación...'
                            : 'Obtener Ubicación Actual',
                      ),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.all(12),
                        backgroundColor: Colors.orange,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    )
                  : Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.lightGreen.shade50,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.green.shade200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Ubicación Obtenida: ✅',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
                            ),
                          ),
                          Text(
                            'Latitud: ${_currentPosition!.latitude.toStringAsFixed(5)}',
                          ),
                          Text(
                            'Longitud: ${_currentPosition!.longitude.toStringAsFixed(5)}',
                          ),
                          TextButton(
                            onPressed: _getCurrentLocation,
                            child: const Text('Re-obtener Ubicación'),
                          ),
                        ],
                      ),
                    ),
              const SizedBox(height: 30),

              // Botón de Envío
              ElevatedButton.icon(
                onPressed: _isLoading ? null : _submitDenuncia,
                icon: _isLoading
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(color: Colors.white),
                      )
                    : const Icon(LucideIcons.send),
                label: Text(
                  _isLoading ? 'Enviando Denuncia...' : 'Enviar Denuncia',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFC80A2E),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  textStyle: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
