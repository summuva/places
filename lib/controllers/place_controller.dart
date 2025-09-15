import 'package:latlong2/latlong.dart';
import 'dart:async';

/// Estado del lugar temporal para UI
class PlaceState {
  final LatLng ubicacion;
  final bool isRed;
  final bool isDragging;
  final bool showButtons;
  
  const PlaceState({
    required this.ubicacion,
    this.isRed = false,
    this.isDragging = false,
    this.showButtons = true,
  });
  
  PlaceState copyWith({
    LatLng? ubicacion,
    bool? isRed,
    bool? isDragging,
    bool? showButtons,
  }) {
    return PlaceState(
      ubicacion: ubicacion ?? this.ubicacion,
      isRed: isRed ?? this.isRed,
      isDragging: isDragging ?? this.isDragging,
      showButtons: showButtons ?? this.showButtons,
    );
  }
}

/// Controlador que maneja la lógica de los lugares
class PlaceController {
  // Propiedades
  LatLng? _temporaryPlaceLocation;
  bool _isAddingPlace = false;
  Timer? _blinkTimer;
  bool _isBlinkRed = true;
  bool _isDragging = false;
  
  // Stream para comunicación con la UI
  final _temporaryPlaceStreamController = StreamController<PlaceState?>.broadcast();
  
  // Getters
  Stream<PlaceState?> get temporaryPlaceStream => _temporaryPlaceStreamController.stream;
  bool get isAddingPlace => _isAddingPlace;
  
  // Métodos
  void startAddingPlace(LatLng location) {
    if (_isAddingPlace) return;
    
    _isAddingPlace = true;
    _temporaryPlaceLocation = location;
    _isBlinkRed = true;
    
    // Iniciar el parpadeo
    _blinkTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _isBlinkRed = !_isBlinkRed;
      _notifyTemporaryPlaceUpdate();
    });
    
    _notifyTemporaryPlaceUpdate();
  }
  
  void startDragging() {
    if (!_isAddingPlace) return;
    _isDragging = true;
    
    // Pausar el parpadeo durante el arrastre
    _blinkTimer?.cancel();
    _blinkTimer = null;
    
    _notifyTemporaryPlaceUpdate();
  }
  
  void stopDragging() {
    if (!_isAddingPlace) return;
    
    // Siempre cambiamos el estado de arrastre a falso
    _isDragging = false;
    
    // Reiniciar el parpadeo
    if (_blinkTimer == null) {
      _isBlinkRed = true;
      _blinkTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        _isBlinkRed = !_isBlinkRed;
        _notifyTemporaryPlaceUpdate();
      });
    }
    
    // Forzar una actualización inmediata con los botones visibles
    _notifyTemporaryPlaceUpdate();
    
    print('PlaceController: arrastre terminado, mostrando botones');
  }
  
  void updateDragPosition(LatLng newPosition) {
    if (!_isAddingPlace) return;
    _temporaryPlaceLocation = newPosition;
    _notifyTemporaryPlaceUpdate();
  }
  
  void cancelAddingPlace() {
    if (!_isAddingPlace) return;
    
    _blinkTimer?.cancel();
    _blinkTimer = null;
    _isAddingPlace = false;
    _temporaryPlaceLocation = null;
    _isDragging = false;
    
    _notifyTemporaryPlaceUpdate();
  }
  
  Future<void> confirmAddingPlace(String nombre, String descripcion) async {
    if (!_isAddingPlace || _temporaryPlaceLocation == null) return;
    
    // Aquí podríamos guardar el lugar en la base de datos
    // Por ahora, solo limpiamos el estado
    
    _blinkTimer?.cancel();
    _blinkTimer = null;
    _isAddingPlace = false;
    _temporaryPlaceLocation = null;
    _isDragging = false;
    
    _notifyTemporaryPlaceUpdate();
  }
  
  void _notifyTemporaryPlaceUpdate() {
    if (!_isAddingPlace || _temporaryPlaceLocation == null) {
      _temporaryPlaceStreamController.add(null);
      return;
    }
    
    _temporaryPlaceStreamController.add(
      PlaceState(
        ubicacion: _temporaryPlaceLocation!,
        isRed: _isDragging ? false : _isBlinkRed,
        isDragging: _isDragging,
        showButtons: !_isDragging, // Mostrar botones solo cuando no se está arrastrando
      )
    );
  }
  
  void dispose() {
    _blinkTimer?.cancel();
    _temporaryPlaceStreamController.close();
  }
}
