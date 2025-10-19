// room_measure_screen.dart

import 'package:flutter/material.dart';
import 'package:ar_flutter_plugin/ar_flutter_plugin.dart';
import 'package:ar_flutter_plugin/datatypes/config_planedetection.dart';
import 'package:ar_flutter_plugin/datatypes/node_types.dart';
import 'package:ar_flutter_plugin/managers/ar_anchor_manager.dart';
import 'package:ar_flutter_plugin/managers/ar_location_manager.dart';
import 'package:ar_flutter_plugin/managers/ar_object_manager.dart';
import 'package:ar_flutter_plugin/managers/ar_session_manager.dart';
import 'package:ar_flutter_plugin/models/ar_anchor.dart';
import 'package:ar_flutter_plugin/models/ar_node.dart';
import 'package:ar_flutter_plugin/models/ar_hittest_result.dart';
import 'package:vector_math/vector_math_64.dart' as vector;

class RoomMeasureScreen extends StatefulWidget {
  const RoomMeasureScreen({super.key});

  @override
  _RoomMeasureScreenState createState() => _RoomMeasureScreenState();
}

class _RoomMeasureScreenState extends State<RoomMeasureScreen> {
  ARSessionManager? arSessionManager;
  ARObjectManager? arObjectManager;
  ARAnchorManager? arAnchorManager;

  List<ARNode> nodes = [];
  List<MeasurementPoint> measurementPoints = [];

  bool isPlaneDetected = false;
  double totalArea = 0.0;
  
  ARHitTestResult? lastHitTestResult;

  @override
  void dispose() {
    arSessionManager?.dispose();
    super.dispose();
  }

  // --- AR INITIALIZATION ---
  void onARViewCreated(
    ARSessionManager arSessionManager,
    ARObjectManager arObjectManager,
    ARAnchorManager arAnchorManager,
    ARLocationManager arLocationManager,
  ) {
    this.arSessionManager = arSessionManager;
    this.arObjectManager = arObjectManager;
    this.arAnchorManager = arAnchorManager;

    this.arSessionManager!.onInitialize(
      showFeaturePoints: false,
      showPlanes: true,
      showWorldOrigin: false,
      handleTaps: false,
    );

    this.arObjectManager!.onInitialize();
    
    // Listen for plane detection
    this.arSessionManager!.onPlaneOrPointTap = onPlaneOrPointTapped;
  }

  void onPlaneOrPointTapped(List<ARHitTestResult> hitTestResults) {
    if (hitTestResults.isNotEmpty) {
      lastHitTestResult = hitTestResults.first;
      if (!isPlaneDetected) {
        setState(() {
          isPlaneDetected = true;
        });
      }
    }
  }

  // --- MEASUREMENT LOGIC ---

  void addPointAtCenter() async {
    if (lastHitTestResult == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No plane detected. Point camera at a flat surface.'),
          duration: Duration(seconds: 2),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // Create anchor from hit test result
    var newAnchor = ARPlaneAnchor(
      transformation: lastHitTestResult!.worldTransform,
    );
    
    bool? anchorAdded = await arAnchorManager!.addAnchor(newAnchor);

    if (anchorAdded != null && anchorAdded) {
      // Create a simple sphere node
      final arNode = ARNode(
        type: NodeType.webGLB,
        uri: "https://github.com/KhronosGroup/glTF-Sample-Models/raw/master/2.0/Sphere/glTF-Binary/Sphere.glb",
        scale: vector.Vector3(0.02, 0.02, 0.02),
        position: vector.Vector3(0.0, 0.0, 0.0),
        rotation: vector.Vector4(1.0, 0.0, 0.0, 0.0),
      );
      
      bool? nodeAdded = await arObjectManager!.addNode(arNode, planeAnchor: newAnchor);
      
      if (nodeAdded != null && nodeAdded) {
        // Get position from transformation matrix
        var position = lastHitTestResult!.worldTransform.getTranslation();
        double? distance;

        if (measurementPoints.isNotEmpty) {
          var lastPoint = measurementPoints.last.position;
          distance = (position - lastPoint).length;
        }

        // Update state
        setState(() {
          nodes.add(arNode);
          measurementPoints.add(
            MeasurementPoint(
              position: position,
              distance: distance,
              node: arNode,
              anchor: newAnchor,
            ),
          );

          if (measurementPoints.length >= 3) {
            totalArea = calculateArea();
          }
        });

        // Show feedback
        String msg = measurementPoints.length >= 2 
            ? 'Point ${measurementPoints.length} • ${distance!.toStringAsFixed(2)} m'
            : 'Point ${measurementPoints.length} added';
            
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(msg),
            duration: const Duration(milliseconds: 800),
            backgroundColor: measurementPoints.length >= 2 ? Colors.green : Colors.blue,
          ),
        );
      }
    }
  }

  double calculateArea() {
    if (measurementPoints.length < 3) return 0.0;

    double area = 0.0;
    for (int i = 0; i < measurementPoints.length; i++) {
      var p1 = measurementPoints[i].position;
      var p2 = measurementPoints[(i + 1) % measurementPoints.length].position;
      area += (p1.x * p2.z - p2.x * p1.z);
    }

    return (area.abs() / 2.0);
  }

  void removePoint(int index) {
    if (index >= measurementPoints.length) return;

    var point = measurementPoints[index];
    
    if (point.node != null) {
      arObjectManager?.removeNode(point.node!);
    }
    if (point.anchor != null) {
      arAnchorManager?.removeAnchor(point.anchor!);
    }

    setState(() {
      nodes.removeAt(index);
      measurementPoints.removeAt(index);
      
      if (measurementPoints.length >= 3) {
        totalArea = calculateArea();
      } else {
        totalArea = 0.0;
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Point removed'),
        duration: Duration(milliseconds: 500),
      ),
    );
  }

  void clearMeasurements() {
    for (var point in measurementPoints) {
      if (point.node != null) {
        arObjectManager?.removeNode(point.node!);
      }
      if (point.anchor != null) {
        arAnchorManager?.removeAnchor(point.anchor!);
      }
    }

    setState(() {
      nodes.clear();
      measurementPoints.clear();
      totalArea = 0.0;
      isPlaneDetected = false;
      lastHitTestResult = null;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('All measurements cleared'),
        duration: Duration(seconds: 1),
      ),
    );
  }

  // --- WIDGET BUILDER ---

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // AR View
          ARView(
            onARViewCreated: onARViewCreated,
            planeDetectionConfig: PlaneDetectionConfig.horizontalAndVertical,
          ),

          // Center Crosshair
          Center(
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
                color: isPlaneDetected 
                    ? Colors.greenAccent.withOpacity(0.5) 
                    : Colors.yellowAccent.withOpacity(0.5),
              ),
              child: Center(
                child: Container(
                  width: 4,
                  height: 4,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),

          // Top Info Panel
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 50, 16, 16),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.black87, Colors.black54],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          isPlaneDetected
                              ? '✓ Tap screen to detect surface, then tap + to place point.'
                              : '○ Point camera at a flat surface...',
                          style: TextStyle(
                            color: isPlaneDetected ? Colors.greenAccent : Colors.yellowAccent,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: const Icon(Icons.close, color: Colors.white, size: 28),
                      ),
                    ],
                  ),
                  if (measurementPoints.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      'Boundary points: ${measurementPoints.length}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // Right Side Panel - Point List
          Positioned(
            right: 0,
            top: 180,
            bottom: 160,
            child: Container(
              width: 120,
              decoration: const BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(12),
                  bottomLeft: Radius.circular(12),
                ),
              ),
              child: measurementPoints.isEmpty
                  ? const Center(
                      child: Text(
                        'No points',
                        style: TextStyle(color: Colors.white54, fontSize: 12),
                        textAlign: TextAlign.center,
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(8),
                      itemCount: measurementPoints.length,
                      itemBuilder: (context, index) {
                        final point = measurementPoints[index];
                        return GestureDetector(
                          onLongPress: () => removePoint(index),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 6),
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.blue.withOpacity(0.6),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'P${index + 1}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 11,
                                  ),
                                ),
                                if (point.distance != null)
                                  Text(
                                    '${point.distance!.toStringAsFixed(2)}m',
                                    style: const TextStyle(
                                      color: Colors.yellowAccent,
                                      fontSize: 10,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),

          // Bottom Control Panel
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: Colors.black87,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Area Display
                  if (measurementPoints.length >= 3)
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.greenAccent, width: 2),
                      ),
                      child: Column(
                        children: [
                          const Text(
                            'Land Area',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${totalArea.toStringAsFixed(2)} m²',
                            style: const TextStyle(
                              color: Colors.greenAccent,
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '≈ ${(totalArea / 10000).toStringAsFixed(4)} hectares',
                            style: const TextStyle(
                              color: Colors.green,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Button Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      // Delete Button
                      _buildCircleButton(
                        icon: Icons.delete,
                        color: Colors.red,
                        onTap: clearMeasurements,
                        size: 60,
                      ),
                      // Add Point Button
                      _buildCircleButton(
                        icon: Icons.add,
                        color: Colors.blue,
                        onTap: addPointAtCenter,
                        size: 80,
                        gradient: true,
                      ),
                      // Camera Button
                      _buildCircleButton(
                        icon: Icons.camera_alt,
                        color: Colors.grey,
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Screenshot function not yet implemented'),
                            ),
                          );
                        },
                        size: 60,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCircleButton({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    required double size,
    bool gradient = false,
  }) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: gradient
            ? LinearGradient(
                colors: [
                  color.withOpacity(0.8),
                  color.withOpacity(1.0),
                ],
              )
            : null,
        color: gradient ? null : color.withOpacity(0.7),
        boxShadow: gradient
            ? [
                BoxShadow(
                  color: color.withOpacity(0.5),
                  blurRadius: 15,
                  spreadRadius: 3,
                )
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Icon(
            icon,
            color: Colors.white,
            size: gradient ? 40 : 28,
          ),
        ),
      ),
    );
  }
}

class MeasurementPoint {
  final vector.Vector3 position;
  final double? distance;
  final ARNode? node;
  final ARPlaneAnchor? anchor;

  MeasurementPoint({
    required this.position,
    this.distance,
    this.node,
    this.anchor,
  });
}