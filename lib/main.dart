import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import 'db_helper.dart';
import 'recorrido.dart';
import 'home_tabs.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // No inicializamos mapa offline aquí, lo haremos en mapa_page.dart
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Recorridos Tracker',
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.blue),
      home: const HomeTabs(),
    );
  }
}

class TrackingPage extends StatefulWidget {
  const TrackingPage({super.key});
  @override
  State<TrackingPage> createState() => _TrackingPageState();
}

class _TrackingPageState extends State<TrackingPage> {
  bool _isTracking = false;
  StreamSubscription<Position>? _sub;
  final List<GeoPoint> _puntos = [];
  List<Recorrido> _guardados = [];

  @override
  void initState() {
    super.initState();
    _loadRecorridos();
  }

  Future<void> _loadRecorridos() async {
    final data = await DBHelper.getRecorridos();
    setState(() => _guardados = data);
  }

  Future<void> _ensurePermission() async {
    final enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) {
      throw Exception('Servicios de ubicación deshabilitados');
    }
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.denied ||
        perm == LocationPermission.deniedForever) {
      throw Exception('Permiso de ubicación denegado');
    }
  }

  Future<void> _start() async {
    try {
      await _ensurePermission();
      _puntos.clear();
      _sub = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.bestForNavigation,
          distanceFilter: 5, // cada 5 metros
        ),
      ).listen((pos) {
        setState(() {
          _puntos.add(GeoPoint(lat: pos.latitude, lng: pos.longitude));
        });
      });
      setState(() => _isTracking = true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _stop() async {
    await _sub?.cancel();
    setState(() => _isTracking = false);
  }

  Future<void> _saveRecorrido() async {
    if (_puntos.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No hay puntos para guardar')),
      );
      return;
    }
    final controller = TextEditingController(text: 'Recorrido ${DateTime.now().toLocal()}');
    final nombre = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Nombre del recorrido'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'Ej: Caminata al parque'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: const Text('Guardar')),
        ],
      ),
    );
    if (nombre == null || nombre.isEmpty) return;

    final rec = Recorrido(
      nombre: nombre,
      fecha: DateTime.now().toUtc(),
      puntos: List.of(_puntos),
    );
    await DBHelper.insertRecorrido(rec);
    await _loadRecorridos();
    setState(() {
      _puntos.clear();
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Recorrido guardado ✅')),
      );
    }
  }

  Future<void> _editNombre(Recorrido r) async {
    final controller = TextEditingController(text: r.nombre);
    final nuevo = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Editar nombre'),
        content: TextField(controller: controller),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: const Text('Guardar')),
        ],
      ),
    );
    if (nuevo == null || nuevo.isEmpty) return;
    r.nombre = nuevo;
    await DBHelper.updateRecorrido(r);
    await _loadRecorridos();
  }

  Future<void> _delete(int id) async {
    await DBHelper.deleteRecorrido(id);
    await _loadRecorridos();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ultimo =
        _puntos.isNotEmpty ? _puntos.last : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Tracking & CRUD')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Controles de tracking
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _isTracking ? _stop : _start,
                    icon: Icon(_isTracking ? Icons.stop : Icons.play_arrow),
                    label: Text(_isTracking ? 'Detener' : 'Iniciar'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isTracking ? null : _saveRecorrido,
                    icon: const Icon(Icons.save),
                    label: const Text('Guardar'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Estado actual
            Card(
              child: ListTile(
                title: Text('Puntos capturados: ${_puntos.length}'),
                subtitle: Text(
                  ultimo != null
                      ? 'Último: lat ${ultimo.lat.toStringAsFixed(6)}, lng ${ultimo.lng.toStringAsFixed(6)}'
                      : 'Aún sin puntos',
                ),
                trailing: IconButton(
                  onPressed: _puntos.isNotEmpty ? () => setState(_puntos.clear) : null,
                  icon: const Icon(Icons.clear_all),
                  tooltip: 'Limpiar puntos (no guardados)',
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Lista de recorridos guardados
            Align(
              alignment: Alignment.centerLeft,
              child: Text('Recorridos guardados', style: Theme.of(context).textTheme.titleMedium),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _guardados.isEmpty
                  ? const Center(child: Text('Sin recorridos todavía'))
                  : ListView.builder(
                      itemCount: _guardados.length,
                      itemBuilder: (ctx, i) {
                        final r = _guardados[i];
                        return Dismissible(
                          key: ValueKey(r.id),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            color: Colors.red,
                            child: const Icon(Icons.delete, color: Colors.white),
                          ),
                          onDismissed: (_) => _delete(r.id!),
                          child: ListTile(
                            title: Text(r.nombre),
                            subtitle: Text(
                              'Fecha: ${r.fecha.toLocal()} • Puntos: ${r.puntos.length}',
                            ),
                            onTap: () => _editNombre(r),
                            trailing: IconButton(
                              icon: const Icon(Icons.edit),
                              onPressed: () => _editNombre(r),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
