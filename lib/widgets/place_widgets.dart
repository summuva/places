import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:latlong2/latlong.dart';
import '../controllers/place_controller.dart';

/// Widget para mostrar el marcador temporal de un lugar nuevo
class TemporaryPlaceMarker extends StatelessWidget {
  final PlaceState placeState;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;
  final Function(LatLng)? onDragUpdate;
  final VoidCallback? onDragStart;
  final VoidCallback? onDragEnd;

  const TemporaryPlaceMarker({
    super.key,
    required this.placeState,
    required this.onCancel,
    required this.onConfirm,
    this.onDragUpdate,
    this.onDragStart,
    this.onDragEnd,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Botones de confirmar/cancelar (solo visibles cuando se indica en el estado)
        if (placeState.showButtons) ...[
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Botón de cancelar (rojo con X)
              _buildActionButton(
                color: Colors.red,
                icon: Icons.close,
                onTap: onCancel,
              ),
              const SizedBox(width: 5),
              // Botón de confirmar (verde con check)
              _buildActionButton(
                color: Colors.green,
                icon: Icons.check,
                onTap: onConfirm,
              ),
            ],
          ),
          const SizedBox(height: 5),
        ],
        // Icono de ubicación que parpadea y se puede arrastrar
        Draggable<String>(
          // Iniciamos el arrastre - garantiza que comience el modo arrastre
          onDragStarted: () {
            onDragStart?.call();
            print('Drag started');
          },
          // Terminamos el arrastre - garantiza que termine el modo arrastre
          onDragEnd: (details) {
            // Siempre llamamos onDragEnd aunque wasAccepted sea false
            // porque necesitamos restablecer el estado del marcador
            onDragEnd?.call();
            print('Drag ended: ${details.wasAccepted}');
          },
          // Llamada cuando se arrastra - para depuración
          onDragUpdate: (details) {
            if (onDragUpdate != null) {
              onDragUpdate?.call(placeState.ubicacion);
            }
          },
          // Garantiza que siempre se acepte el arrastre
          ignoringFeedbackPointer: false,
          // Elemento que aparece en la posición original durante el arrastre
          childWhenDragging: Container(
            width: 30,
            height: 30,
          ),
          // Elemento que se arrastra
          feedback: Material(
            color: Colors.transparent,
            child: Icon(
              Icons.place,
              color: Colors.orange,
              size: 40,
            ),
          ),
          // El elemento que se muestra cuando no se está arrastrando
          child: Icon(
            Icons.place,
            color: placeState.isDragging 
                ? Colors.orange 
                : (placeState.isRed ? Colors.red : Colors.black),
            size: 30,
          ),
          // Datos que se transportan durante el arrastre (no los usamos realmente)
          data: "place_marker",
        ),
        // Indicador visual para arrastrar (solo visible cuando no se está arrastrando)
        if (!placeState.isDragging)
          const Text(
            'Arrastra para mover',
            style: TextStyle(
              fontSize: 8,
              backgroundColor: Colors.white70,
            ),
          ),
      ],
    );
  }
  
  Widget _buildActionButton({
    required Color color,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 3,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Icon(
          icon,
          color: Colors.white,
          size: 16,
        ),
      ),
    );
  }
}

/// Dialog para ingresar datos del lugar
class PlaceFormDialog extends StatefulWidget {
  const PlaceFormDialog({super.key});

  @override
  State<PlaceFormDialog> createState() => _PlaceFormDialogState();
}

class _PlaceFormDialogState extends State<PlaceFormDialog> {
  final TextEditingController _nombreController = TextEditingController();
  final TextEditingController _descripcionController = TextEditingController();

  @override
  void dispose() {
    _nombreController.dispose();
    _descripcionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoAlertDialog(
      title: const Text('Agregar nuevo lugar'),
      content: Column(
        children: [
          const SizedBox(height: 10),
          CupertinoTextField(
            controller: _nombreController,
            placeholder: 'Nombre del lugar',
            padding: const EdgeInsets.all(10),
          ),
          const SizedBox(height: 10),
          CupertinoTextField(
            controller: _descripcionController,
            placeholder: 'Descripción',
            padding: const EdgeInsets.all(10),
            minLines: 3,
            maxLines: 5,
          ),
        ],
      ),
      actions: [
        CupertinoDialogAction(
          isDestructiveAction: true,
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        CupertinoDialogAction(
          onPressed: () {
            Navigator.pop(context, {
              'nombre': _nombreController.text.trim(),
              'descripcion': _descripcionController.text.trim(),
            });
          },
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
