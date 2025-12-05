import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:evaluacion_app/models/denuncia.dart';
import 'package:evaluacion_app/services/api_service.dart';
import 'package:evaluacion_app/services/auth_service.dart';
import 'package:evaluacion_app/widgets/ngrok_image.dart';

class DenunciaListPage extends StatefulWidget {
  const DenunciaListPage({super.key});

  @override
  State<DenunciaListPage> createState() => _DenunciaListPageState();
}

class _DenunciaListPageState extends State<DenunciaListPage> {
  late Future<List<Denuncia>> _denunciasFuture;

  @override
  void initState() {
    super.initState();
    // Inicia la carga de datos al iniciar la pantalla
    _loadDenuncias();
  }

  Future<void> _loadDenuncias() async {
    final apiService = Provider.of<ApiService>(context, listen: false);
    setState(() {
      _denunciasFuture = apiService.getDenuncias();
    });
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}-${date.month.toString().padLeft(2, '0')}-${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Listado de Denuncias'),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.logOut),
            tooltip: 'Cerrar Sesión',
            onPressed: () async {
              final authService = Provider.of<AuthService>(context, listen: false);
              await authService.logout();
              if (context.mounted) {
                Navigator.pushReplacementNamed(context, '/login');
              }
            },
          ),
          IconButton(
            icon: const Icon(LucideIcons.plusCircle),
            tooltip: 'Nueva Denuncia',
            onPressed: () async {
              // Navega al formulario y espera el resultado (true si se creó una denuncia)
              final result = await Navigator.pushNamed(context, '/new');
              if (result == true) {
                // Si la denuncia fue creada, recarga la lista
                _loadDenuncias();
              }
            },
          ),
          IconButton(
            icon: const Icon(LucideIcons.refreshCw),
            tooltip: 'Recargar',
            onPressed: _loadDenuncias,
          ),
        ],
      ),
      body: FutureBuilder<List<Denuncia>>(
        future: _denunciasFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(30.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      LucideIcons.alertTriangle,
                      color: Colors.red,
                      size: 40,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Error: ${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.red),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: _loadDenuncias,
                      child: const Text('Reintentar'),
                    ),
                  ],
                ),
              ),
            );
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(LucideIcons.inbox, color: Colors.grey, size: 50),
                  SizedBox(height: 10),
                  Text(
                    'No hay denuncias registradas.',
                    style: TextStyle(color: Colors.grey, fontSize: 16),
                  ),
                  Text(
                    'Pulsa el "+" para crear una.',
                    style: TextStyle(color: Colors.grey, fontSize: 14),
                  ),
                ],
              ),
            );
          } else {
            // Muestra el listado de denuncias con pull-to-refresh
            final denuncias = snapshot.data!;
            return RefreshIndicator(
              onRefresh: _loadDenuncias,
              child: ListView.builder(
                itemCount: denuncias.length,
                itemBuilder: (context, index) {
                  final denuncia = denuncias[index];
                  return DenunciaListItem(denuncia: denuncia);
                },
              ),
            );
          }
        },
      ),
    );
  }
}

class DenunciaListItem extends StatelessWidget {
  final Denuncia denuncia;

  const DenunciaListItem({super.key, required this.denuncia});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: InkWell(
        onTap: () async {
          // Navega al detalle de la denuncia
          await Navigator.pushNamed(context, '/detail', arguments: denuncia.id);
          // Al volver, recargamos la lista por si hubo algún cambio (aunque en este caso es solo lectura)
          if (context.mounted) {
            // Llamamos a la función de recarga del listado principal
            final listPageState = context
                .findAncestorStateOfType<_DenunciaListPageState>();
            listPageState?._loadDenuncias();
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Row(
            children: [
              // Miniatura de la imagen
              ClipRRect(
                borderRadius: BorderRadius.circular(8.0),
                child: NgrokImage(
                  imageUrl: denuncia.fotoUrl,
                  width: 60,
                  height: 60,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 12),
              // Correo y Descripción
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      denuncia.correo,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      denuncia.descripcion,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ),
              // Icono de navegación
              const Icon(LucideIcons.chevronRight, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }
}
