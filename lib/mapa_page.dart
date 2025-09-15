import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'controllers/place_controller.dart';
import 'widgets/place_widgets.dart';

class MapaPage extends StatefulWidget {
  const MapaPage({super.key});

  @override
  State<MapaPage> createState() => _MapaPageState();
}

class _MapaPageState extends State<MapaPage> {
  // MARK: - Properties
  LatLng? _posicionActual;
  bool _cargandoPosicion = false;
  final MapController _mapController = MapController();
  final PlaceController _placeController = PlaceController();
  
  // Constantes
  static const LatLng _posicionPorDefecto = LatLng(40.4168, -3.7038); // Madrid
  static const double _zoomInicial = 15.0;

  // MARK: - Lifecycle Methods
  @override
  void initState() {
    super.initState();
    _obtenerPosicionActual();
  }

  @override
  void dispose() {
    _placeController.dispose();
    super.dispose();
  }

  // MARK: - Location Methods
  /// Verifica los permisos de ubicación y solicita si es necesario
  Future<LocationPermission> _verificarPermisos() async {
    // Verificar si los servicios de ubicación están habilitados
    bool servicioHabilitado = await Geolocator.isLocationServiceEnabled();
    if (!servicioHabilitado) {
      throw Exception('Los servicios de ubicación están desactivados');
    }

    // Verificar permisos de ubicación
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('Permisos de ubicación denegados');
      }
    }
    
    if (permission == LocationPermission.deniedForever) {
      throw Exception('Permisos de ubicación denegados permanentemente');
    }
    
    return permission;
  }

  /// Obtiene la posición actual del usuario
  Future<Position> _obtenerPosicion() async {
    return await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
      timeLimit: const Duration(seconds: 10),
    );
  }

  /// Método principal para obtener y actualizar la posición del usuario
  Future<void> _obtenerPosicionActual() async {
    setState(() {
      _cargandoPosicion = true;
    });

    try {
      await _verificarPermisos();
      final posicion = await _obtenerPosicion();
      
      print('Posición obtenida: ${posicion.latitude}, ${posicion.longitude}');
      
      final newPosition = LatLng(posicion.latitude, posicion.longitude);
      setState(() {
        _posicionActual = newPosition;
        _cargandoPosicion = false;
      });
      
      _centrarMapa(newPosition);
    } catch (e) {
      _manejarError(e);
    }
  }

  /// Centra el mapa en la posición especificada
  void _centrarMapa(LatLng posicion) {
    _mapController.move(posicion, _zoomInicial);
  }

  /// Maneja errores durante la obtención de la posición
  void _manejarError(dynamic error) {
    print('Error al obtener ubicación: $error');
    setState(() {
      _cargandoPosicion = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Error al obtener ubicación: $error')),
    );
  }
  
  // MARK: - Place Management
  
  /// Inicia el proceso de añadir un nuevo lugar
  void _agregarNuevoLugar() {
    if (_posicionActual == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se ha podido determinar tu ubicación')),
      );
      return;
    }
    
    // Inicia el marcador temporal
    _placeController.startAddingPlace(_posicionActual!);
  }
  
  /// Maneja el arrastre del marcador temporal
  void _handleDrag() {
    // Simplemente notificamos al controlador que estamos en modo arrastre
    if (_placeController.isAddingPlace) {
      _placeController.startDragging();
    }
  }
  
  /// Cancela la adición del nuevo lugar
  void _cancelarAgregarLugar() {
    _placeController.cancelAddingPlace();
  }
  
  /// Confirma la adición del nuevo lugar, mostrando el diálogo
  void _confirmarAgregarLugar() async {
    // Mostrar diálogo para ingresar datos
    final result = await showCupertinoDialog<Map<String, String>>(
      context: context,
      builder: (context) => const PlaceFormDialog(),
    );
    
    // Si el usuario cancela, no hacer nada
    if (result == null || result['nombre']!.isEmpty) {
      _placeController.cancelAddingPlace();
      return;
    }
    
    // Guardar el lugar con los datos ingresados
    await _placeController.confirmAddingPlace(
      result['nombre']!,
      result['descripcion']!,
    );
    
    // Notificar al usuario
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lugar "${result['nombre']}" guardado')),
      );
    }
  }

  // MARK: - UI Components
  /// Construye la capa de mosaicos (tiles) del mapa
  TileLayer _buildTileLayer() {
    return TileLayer(
      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      userAgentPackageName: 'com.example.places01',
    );
  }

  /// Construye la capa de marcadores para la posición del usuario
  MarkerLayer? _buildMarkerLayer() {
    if (_posicionActual == null) return null;
    
    return MarkerLayer(
      markers: [
        Marker(
          width: 80.0,
          height: 80.0,
          point: _posicionActual!,
          child: _buildLocationMarker(),
        ),
      ],
    );
  }

  /// Construye el widget para el marcador de ubicación
  Widget _buildLocationMarker() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.blue.withOpacity(0.2),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
      ),
      width: 30,
      height: 30,
      child: const Icon(
        Icons.my_location,
        color: Colors.blue,
        size: 20,
      ),
    );
  }
  
  /// Construye el botón para agregar un nuevo lugar
  Widget _buildAddPlaceButton() {
    return Positioned(
      bottom: 80, // Encima del botón de ubicación
      right: 16,
      child: FloatingActionButton.extended(
        onPressed: _agregarNuevoLugar,
        icon: const Icon(Icons.add_location),
        label: const Text('Place'),
        backgroundColor: Colors.green,
      ),
    );
  }

  /// Construye el botón de ubicación
  Widget _buildLocationButton() {
    return Positioned(
      bottom: 16,
      right: 16,
      child: FloatingActionButton(
        onPressed: _obtenerPosicionActual,
        child: const Icon(Icons.my_location),
      ),
    );
  }

  /// Construye el indicador de carga
  Widget? _buildLoadingIndicator() {
    if (!_cargandoPosicion) return null;
    
    return const Center(
      child: CircularProgressIndicator(),
    );
  }

  // MARK: - Build Method
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mapa'),
      ),
      body: Stack(
        children: [
          // Envolver el FlutterMap con DragTarget para capturar cuando se suelta el marcador
          DragTarget<String>(
            // Esto se llama cuando se acepta el drop
            onAccept: (_) {
              // No hacemos nada aquí, solo necesitamos registrar el objetivo
              _placeController.stopDragging();
            },
            // Siempre aceptar cualquier elemento arrastrable
            onWillAccept: (_) => true,
            // Esto se llama cuando el drag pasa sobre el target
            onMove: (details) {
              // Calcular la posición en el mapa basado en donde está el cursor
              if (_placeController.isAddingPlace) {
                try {
                  // Convertir la posición del puntero a coordenadas locales del mapa
                  final RenderBox renderBox = context.findRenderObject() as RenderBox;
                  final localPosition = renderBox.globalToLocal(details.offset);
                  
                  // Convertir coordenadas locales a coordenadas del mapa (lat/lng)
                  // Esto es un enfoque simplificado, pero debería dar una mejor experiencia
                  if (_mapController.bounds != null) {
                    final bounds = _mapController.bounds!;
                    final sw = bounds.southWest;
                    final ne = bounds.northEast;
                    
                    final percentX = localPosition.dx / renderBox.size.width;
                    final percentY = localPosition.dy / renderBox.size.height;
                    
                    final lng = sw.longitude + (ne.longitude - sw.longitude) * percentX;
                    final lat = ne.latitude - (ne.latitude - sw.latitude) * percentY;
                    
                    _placeController.updateDragPosition(LatLng(lat, lng));
                  }
                } catch (e) {
                  print('Error al calcular posición del arrastre: $e');
                }
              }
            },
            // Builder para la UI
            builder: (context, candidateItems, rejectedItems) {
              return FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: _posicionActual ?? _posicionPorDefecto,
                  initialZoom: _zoomInicial,
                  // Permitir que al hacer tap en cualquier parte del mapa, se mueva el marcador
                  onTap: (_, point) {
                    if (_placeController.isAddingPlace) {
                      _placeController.updateDragPosition(point);
                    }
                  },
                ),
                children: [
                  _buildTileLayer(),
                  if (_posicionActual != null) _buildMarkerLayer()!,
                  
                  // Marcador temporal para nuevo lugar
                  StreamBuilder<PlaceState?>(
                    stream: _placeController.temporaryPlaceStream,
                    builder: (context, snapshot) {
                      if (!snapshot.hasData || snapshot.data == null) {
                        return const SizedBox.shrink();
                      }
                      
                      final placeState = snapshot.data!;
                      return MarkerLayer(
                        markers: [
                          Marker(
                            width: 80.0,
                            height: 80.0,
                            point: placeState.ubicacion,
                            // Permitir que el marcador se mueva con el gesto de arrastrar
                            child: TemporaryPlaceMarker(
                              placeState: placeState,
                              onCancel: _cancelarAgregarLugar,
                              onConfirm: _confirmarAgregarLugar,
                              onDragStart: () {
                                print('MapaPage: comenzando arrastre');
                                _placeController.startDragging();
                              },
                              onDragEnd: () {
                                print('MapaPage: terminando arrastre');
                                _placeController.stopDragging();
                              },
                              onDragUpdate: (_) => _handleDrag(),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              );
            },
          ),
          if (_cargandoPosicion) _buildLoadingIndicator()!,
          _buildLocationButton(),
          _buildAddPlaceButton(),
        ],
      ),
    );
  }
}