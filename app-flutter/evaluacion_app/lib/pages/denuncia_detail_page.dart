import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:evaluacion_app/models/denuncia.dart';
import 'package:evaluacion_app/services/api_service.dart';

// Importa Google Maps (si estás haciendo el bonus)
// import 'package:google_maps_flutter/google_maps_flutter.dart';

class DenunciaDetailPage extends StatefulWidget {
  const DenunciaDetailPage({super.key});

  @override
  State<DenunciaDetailPage> createState() => _DenunciaDetailPageState();
}

class _DenunciaDetailPageState extends State<DenunciaDetailPage> {
  late Future<Denuncia> _denunciaDetailFuture;
  int? _denunciaId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Obtener el ID de la denuncia de los argumentos de la ruta
    final id = ModalRoute.of(context)!.settings.arguments as int?;
    if (id != null && id != _denunciaId) {
      _denunciaId = id;
      _loadDenunciaDetail(id);
    }
  }

  // Carga el detalle
  void _loadDenunciaDetail(int id) {
    final apiService = Provider.of<ApiService>(context, listen: false);
    setState(() {
      _denunciaDetailFuture = apiService.getDenunciaDetail(id);
    });
  }

  String _formatDate(DateTime date) {
    return 'Día: ${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year} Hora: ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    if (_denunciaId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Error')),
        body: const Center(child: Text('ID de denuncia no proporcionado.')),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text('Detalle Denuncia #${_denunciaId}')),
      body: FutureBuilder<Denuncia>(
        future: _denunciaDetailFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(
              child: Text('Error al cargar detalle: ${snapshot.error}'),
            );
          } else if (!snapshot.hasData) {
            return const Center(child: Text('Denuncia no encontrada.'));
          } else {
            final denuncia = snapshot.data!;
            return SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Foto
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10.0),
                    child: Image.network(
                      denuncia.fotoUrl,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: 250,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          width: double.infinity,
                          height: 250,
                          color: Colors.red.shade100,
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                LucideIcons.imageOff,
                                color: Colors.red,
                                size: 50,
                              ),
                              SizedBox(height: 10),
                              Text(
                                'No se pudo cargar la imagen.',
                                style: TextStyle(color: Colors.red),
                              ),
                            ],
                          ),
                        );
                      },
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return Container(
                          width: double.infinity,
                          height: 250,
                          color: Colors.grey.shade200,
                          child: Center(
                            child: CircularProgressIndicator(
                              value: loadingProgress.expectedTotalBytes != null
                                  ? loadingProgress.cumulativeBytesLoaded /
                                        loadingProgress.expectedTotalBytes!
                                  : null,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Tarjeta de Información
                  Card(
                    elevation: 3,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildDetailRow(
                            context,
                            LucideIcons.mail,
                            'Correo',
                            denuncia.correo,
                          ),
                          _buildDivider(),
                          _buildDetailRow(
                            context,
                            LucideIcons.clock,
                            'Fecha',
                            _formatDate(denuncia.fecha),
                          ),
                          _buildDivider(),
                          _buildDetailRow(
                            context,
                            LucideIcons.fileText,
                            'Descripción',
                            denuncia.descripcion,
                          ),
                          _buildDivider(),
                          _buildDetailRow(
                            context,
                            LucideIcons.mapPin,
                            'Coordenadas',
                            'Lat: ${denuncia.ubicacionLat.toStringAsFixed(5)}, Lng: ${denuncia.ubicacionLng.toStringAsFixed(5)}',
                          ),

                          // --- BONUS MAPA (Si implementas google_maps_flutter) ---
                          // const SizedBox(height: 10),
                          // const Text('Ubicación en Mapa (BONUS):', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          // const SizedBox(height: 10),
                          // Container(
                          //   height: 200,
                          //   decoration: BoxDecoration(
                          //     border: Border.all(color: Colors.grey.shade300),
                          //     borderRadius: BorderRadius.circular(10),
                          //   ),
                          //   child: GoogleMap(
                          //     initialCameraPosition: CameraPosition(
                          //       target: LatLng(denuncia.ubicacionLat, denuncia.ubicacionLng),
                          //       zoom: 15,
                          //     ),
                          //     markers: {
                          //       Marker(
                          //         markerId: const MarkerId("denuncia"),
                          //         position: LatLng(denuncia.ubicacionLat, denuncia.ubicacionLng),
                          //         infoWindow: const InfoWindow(title: "Lugar de la Denuncia"),
                          //       )
                          //     },
                          //     myLocationButtonEnabled: false,
                          //   ),
                          // ),
                          // --- FIN BONUS MAPA ---
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          }
        },
      ),
    );
  }

  // Widget auxiliar para simplificar la vista de detalles
  Widget _buildDetailRow(
    BuildContext context,
    IconData icon,
    String title,
    String value,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Theme.of(context).primaryColor, size: 24),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Colors.grey.shade700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(value, style: const TextStyle(fontSize: 16)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 5.0),
      child: Divider(height: 1, color: Colors.grey),
    );
  }
}
