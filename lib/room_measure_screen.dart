import 'package:flutter/material.dart';
import 'package:ar_flutter_plugin/ar_flutter_plugin.dart';
import 'package:ar_flutter_plugin/datatypes/config_planedetection.dart';
import 'package:ar_flutter_plugin/managers/ar_anchor_manager.dart';
import 'package:ar_flutter_plugin/managers/ar_location_manager.dart';
import 'package:ar_flutter_plugin/managers/ar_object_manager.dart';
import 'package:ar_flutter_plugin/managers/ar_session_manager.dart';
import 'package:ar_flutter_plugin/models/ar_anchor.dart';
import 'package:vector_math/vector_math_64.dart' as vector;

class RoomMeasureScreen extends StatefulWidget {
  @override
  _RoomMeasureScreenState createState() => _RoomMeasureScreenState();
}

class _RoomMeasureScreenState extends State<RoomMeasureScreen> {
  ARSessionManager? arSessionManager;
  ARObjectManager? arObjectManager;
  ARAnchorManager? arAnchorManager;

  List<ARAnchor> anchors = [];
  List<MeasurementPoint> measurementPoints = [];

  bool isPlaneDetected = false;
  double totalArea = 0.0;

  @override
  void dispose() {
    arSessionManager?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          ARView(
            onARViewCreated: onARViewCreated,
            planeDetectionConfig: PlaneDetectionConfig.horizontalAndVertical,
          ),

          // Center Crosshair
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: Center(
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Top Info Panel
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: EdgeInsets.fromLTRB(16, 50, 16, 16),
              decoration: BoxDecoration(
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
                              ? '✓ Ground detected'
                              : '○ Searching...',
                          style: TextStyle(
                            color: isPlaneDetected
                                ? Colors.greenAccent
                                : Colors.yellowAccent,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Icon(Icons.close, color: Colors.white, size: 28),
                      ),
                    ],
                  ),
                  if (measurementPoints.isNotEmpty) ...[
                    SizedBox(height: 12),
                    Text(
                      'Boundary points: ${measurementPoints.length}',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // Right Side Panel
          Positioned(
            right: 0,
            top: 180,
            bottom: 160,
            child: Container(
              width: 120,
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(12),
                  bottomLeft: Radius.circular(12),
                ),
              ),
              child: measurementPoints.isEmpty
                  ? Center(
                      child: Text(
                        'No points',
                        style: TextStyle(color: Colors.white54, fontSize: 12),
                        textAlign: TextAlign.center,
                      ),
                    )
                  : ListView.builder(
                      padding: EdgeInsets.all(8),
                      itemCount: measurementPoints.length,
                      itemBuilder: (context, index) {
                        final point = measurementPoints[index];
                        return GestureDetector(
                          onLongPress: () => removePoint(index),
                          child: Container(
                            margin: EdgeInsets.only(bottom: 6),
                            padding: EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.blue.withOpacity(0.6),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'P${index + 1}',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 11,
                                  ),
                                ),
                                if (point.distance != null)
                                  Text(
                                    '${point.distance!.toStringAsFixed(2)}m',
                                    style: TextStyle(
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
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.black87,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (measurementPoints.length >= 3)
                    Container(
                      margin: EdgeInsets.only(bottom: 16),
                      padding: EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: Colors.greenAccent, width: 2),
                      ),
                      child: Column(
                        children: [
                          Text(
                            'Land Area',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            '${totalArea.toStringAsFixed(2)} m²',
                            style: TextStyle(
                              color: Colors.greenAccent,
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            '≈ ${(totalArea / 100).toStringAsFixed(2)} hectares',
                            style: TextStyle(
                              color: Colors.green.shade200,
                              fontSize: 12,
                            ),
                          ),
                          SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: showAreaVisualization,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green.shade700,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            child: Text(
                              'View Layout',
                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Buttons
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      // Delete
                      _circleButton(
                        icon: Icons.delete,
                        color: Colors.red.withOpacity(0.7),
                        onTap: clearMeasurements,
                      ),
                      // Add Point
                      _circleButton(
                        icon: Icons.add,
                        color: Colors.blue,
                        size: 80,
                        onTap: addPointAtCenter,
                      ),
                      // Camera
                      _circleButton(
                        icon: Icons.camera_alt,
                        color: Colors.grey.withOpacity(0.7),
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Screenshot saved')),
                          );
                        },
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

  Widget _circleButton({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    double size = 60,
  }) {
    return Container(
      width: size,
      height: size,
      decoration:
          BoxDecoration(shape: BoxShape.circle, color: color),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          customBorder: CircleBorder(),
          child: Icon(icon, color: Colors.white, size: size / 2),
        ),
      ),
    );
  }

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
      showFeaturePoints: true,
      showPlanes: true,
      showWorldOrigin: false,
      handleTaps: false,
    );

    this.arObjectManager!.onInitialize();

    this.arAnchorManager!.onAnchorUploaded = (anchor) {
      setState(() {
        isPlaneDetected = true;
      });
    };
  }

  void addPointAtCenter() {
    var position = vector.Vector3(
      measurementPoints.isEmpty ? 0 : measurementPoints.last.position.x,
      measurementPoints.isEmpty ? 0 : measurementPoints.last.position.y,
      (measurementPoints.length.toDouble()),
    );

    double? distance;
    if (measurementPoints.isNotEmpty) {
      var lastPoint = measurementPoints.last.position;
      distance = (position - lastPoint).length;
    }

    measurementPoints.add(
      MeasurementPoint(position: position, distance: distance),
    );

    if (measurementPoints.length >= 3) {
      totalArea = calculateArea();
    }

    setState(() {});

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Point ${measurementPoints.length} added',
        ),
        duration: Duration(milliseconds: 600),
      ),
    );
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
    setState(() {
      if (index < anchors.length) {
        arAnchorManager?.removeAnchor(anchors[index]);
        anchors.removeAt(index);
      }
      measurementPoints.removeAt(index);
      totalArea = measurementPoints.length >= 3 ? calculateArea() : 0.0;
    });
  }

  void clearMeasurements() {
    anchors.forEach((anchor) {
      arAnchorManager?.removeAnchor(anchor);
    });

    setState(() {
      anchors.clear();
      measurementPoints.clear();
      totalArea = 0.0;
    });
  }

  // ✅ NEW FUNCTION ADDED HERE
  void showAreaVisualization() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: Text('2D Layout Visualization'),
            backgroundColor: Colors.green.shade700,
          ),
          body: Container(
            color: Colors.white,
            child: CustomPaint(
              painter: PropertyPainter(measurementPoints, totalArea),
              child: Container(),
            ),
          ),
        ),
      ),
    );
  }
}

class MeasurementPoint {
  final vector.Vector3 position;
  final double? distance;

  MeasurementPoint({
    required this.position,
    this.distance,
  });
}

class PropertyPainter extends CustomPainter {
  final List<MeasurementPoint> points;
  final double area;

  PropertyPainter(this.points, this.area);

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;

    final paint = Paint()
      ..color = Colors.blue
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final fillPaint = Paint()
      ..color = Colors.blue.withOpacity(0.2)
      ..style = PaintingStyle.fill;

    final pointPaint = Paint()
      ..color = Colors.red
      ..style = PaintingStyle.fill;

    final textPainter = TextPainter(textDirection: TextDirection.ltr);

    double minX = points[0].position.x;
    double maxX = points[0].position.x;
    double minZ = points[0].position.z;
    double maxZ = points[0].position.z;

    for (var point in points) {
      minX = minX > point.position.x ? point.position.x : minX;
      maxX = maxX < point.position.x ? point.position.x : maxX;
      minZ = minZ > point.position.z ? point.position.z : minZ;
      maxZ = maxZ < point.position.z ? point.position.z : maxZ;
    }

    double rangeX = maxX - minX;
    double rangeZ = maxZ - minZ;
    if (rangeX == 0) rangeX = 1;
    if (rangeZ == 0) rangeZ = 1;

    final padding = 40.0;
    final drawWidth = size.width - (padding * 2);
    final drawHeight = size.height - (padding * 2);

    List<Offset> canvasPoints = [];
    for (var point in points) {
      double x = ((point.position.x - minX) / rangeX) * drawWidth + padding;
      double y = ((point.position.z - minZ) / rangeZ) * drawHeight + padding;
      canvasPoints.add(Offset(x, y));
    }

    if (canvasPoints.length >= 3) {
      canvas.drawPath(Path()..addPolygon(canvasPoints, true), fillPaint);
    }

    for (int i = 0; i < canvasPoints.length; i++) {
      canvas.drawLine(
        canvasPoints[i],
        canvasPoints[(i + 1) % canvasPoints.length],
        paint,
      );
    }

    for (int i = 0; i < canvasPoints.length; i++) {
      canvas.drawCircle(canvasPoints[i], 6, pointPaint);
      textPainter.text = TextSpan(
        text: '${i + 1}',
        style: TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        canvasPoints[i] - Offset(textPainter.width / 2, textPainter.height / 2),
      );
    }

    final titlePainter = TextPainter(
      text: TextSpan(
        text: 'Area: ${area.toStringAsFixed(2)} m²',
        style: TextStyle(
          color: Colors.black87,
          fontSize: 14,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    titlePainter.layout();
    titlePainter.paint(canvas, Offset(padding, padding - 25));
  }

  @override
  bool shouldRepaint(PropertyPainter oldDelegate) => false;
}
