import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_joystick/flutter_joystick.dart';
import 'package:camera/camera.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import '../services/telemetry_service.dart';
import 'connection_screen.dart';

class DroneControlScreen extends StatefulWidget {
  final int operatorId;
  const DroneControlScreen({Key? key, required this.operatorId})
      : super(key: key);

  @override
  _DroneControlScreenState createState() => _DroneControlScreenState();
}

class _DroneControlScreenState extends State<DroneControlScreen> {
  // Connection
  final TelemetryService _telemetry = TelemetryService();

  // Colors
  final Color primaryColor = Colors.amber[800]!;

  // Camera & Settings
  CameraController? _cameraController;
  Future<void>? _initializeControllerFuture;
  List<CameraDescription> _cameras = [];
  bool _isCameraInitialized = false;

  bool _isRecording = false;
  String _selectedMode = 'Flight'; // Default to Flight for safety
  String _resolution = '1080p'; // Options: 720p, 1080p, 2.7K, 4K
  String _aspectRatio = '16:9'; // Options: 16:9, 4:3, 1:1
  double _storageUsed = 64.5;
  double _storageTotal = 128.0;

  @override
  void initState() {
    super.initState();
    _telemetry.addListener(_onTelemetryUpdate);
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isNotEmpty) {
        // Use the first camera (usually webcam 0)
        _cameraController = CameraController(
          _cameras.first,
          ResolutionPreset.high,
          enableAudio: true,
        );

        _initializeControllerFuture = _cameraController!.initialize();
        await _initializeControllerFuture;
        if (mounted) {
          setState(() {
            _isCameraInitialized = true;
          });
        }
      } else {
        print("No cameras found");
      }
    } catch (e) {
      print("Camera initialization error: $e");
    }
  }

  @override
  void dispose() {
    _telemetry.removeListener(_onTelemetryUpdate);
    _cameraController?.dispose();
    super.dispose();
  }

  void _onTelemetryUpdate() {
    setState(() {}); // Rebuild on service state change
  }

  Future<void> _disconnect() async {
    await _telemetry.disconnect();
    // Optionally pop back to connection screen
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (context) => const ConnectionScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[900],
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          // 1. Camera Feed Placeholder (Background)
          // 1. Camera Feed (Webcam)
          if (_isCameraInitialized && _cameraController != null)
            Container(
              height: double.infinity,
              width: double.infinity,
              child: CameraPreview(_cameraController!),
            )
          else
            Container(
              color: Colors.black,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.videocam_off, color: Colors.white24, size: 64),
                    SizedBox(height: 16),
                    Text(
                      "Searching for Camera...",
                      style: TextStyle(color: Colors.white24, fontSize: 16),
                    ),
                  ],
                ),
              ),
            ),

          // 2. Custom Header (Telemetry + Battery)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: Row(
                  children: [
                    // Telemetry
                    _buildTelemetryItem("ALT",
                        "${_telemetry.telemetryData.altitude.toStringAsFixed(1)} m"),
                    SizedBox(width: 12),
                    _buildTelemetryItem("SPD",
                        "${_telemetry.telemetryData.speed.toStringAsFixed(1)} m/s"),
                    SizedBox(width: 12),
                    _buildTelemetryItem("MODE", _telemetry.telemetryData.mode,
                        color: _telemetry.telemetryData.isArmed
                            ? Colors.green
                            : Colors.red),

                    Spacer(),

                    // Connection Status (Status Icon)
                    _buildConnectionStatus(),
                    SizedBox(width: 8),

                    // Battery
                    _buildBatteryIndicator(),
                  ],
                ),
              ),
            ),
          ),

          // 2. HUD Overlay (Telemetry)
          SafeArea(
            child: Column(
              children: [
                SizedBox(height: 60), // Space for AppBar
                // Telemetry moved to AppBar
                // Connection Panel moved to Stack Overlay
              ],
            ),
          ),

          // 3. Controls Layer
          // Left Joystick: Directional Control (Forward/Back/Left/Right)
          Positioned(
            bottom: 40,
            right: 40,
            child: Column(
              children: [
                Text("DIRECTION",
                    style: TextStyle(color: Colors.white54, fontSize: 10)),
                SizedBox(height: 8),
                Joystick(
                  mode: JoystickMode.all,
                  listener: (details) {
                    // Only print direction messages
                    // Drone controls its own speed based on joystick input
                    // Print direction based on joystick position
                    if (details.y < -0.3) {
                      print("مرحبا للأمام");
                    } else if (details.y > 0.3) {
                      print("مرحبا للخلف");
                    }

                    if (details.x > 0.3) {
                      print("مرحبا لليمين");
                    } else if (details.x < -0.3) {
                      print("مرحبا لليسار");
                    }
                  },
                  base: JoystickBase(
                    decoration: JoystickBaseDecoration(
                      color: Colors.white10,
                      drawArrows: true,
                    ),
                  ),
                  stick: JoystickStick(
                    decoration: JoystickStickDecoration(
                      color: primaryColor.withOpacity(0.8),
                    ),
                  ),
                ),
              ],
            ),
          ),

          //Right Joystick: Throttle Control (Takeoff/Landing Only)
          Positioned(
            bottom: 40,
            left: 40,
            child: Column(
              children: [
                Text("THROTTLE",
                    style: TextStyle(color: Colors.white54, fontSize: 10)),
                SizedBox(height: 8),
                Joystick(
                  mode: JoystickMode.vertical,
                  listener: (details) {
                    // Only print throttle messages
                    // Drone controls its own altitude based on joystick input
                    // Print throttle action
                    if (details.y < -0.3) {
                      print("مرحبا الإقلاع");
                    } else if (details.y > 0.3) {
                      print("مرحبا الهبوط");
                    }
                  },
                  base: JoystickBase(
                    decoration: JoystickBaseDecoration(
                      color: Colors.white10,
                      drawArrows: true,
                    ),
                  ),
                  stick: JoystickStick(
                    decoration: JoystickStickDecoration(
                      color: primaryColor.withOpacity(0.8),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 4. Action Buttons (Center Bottom)
          Positioned(
            bottom: 50,
            left: 0,
            right: 0,
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment:
                    CrossAxisAlignment.end, // Align items to bottom
                children: [
                  FloatingActionButton(
                    heroTag: "landing_btn",
                    onPressed: _telemetry.telemetryData.isArmed
                        ? () {
                            // Send land command to drone
                            _telemetry.sendCommand("LAND");
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                content: Text("Landing Command Sent")));
                          }
                        : null,
                    backgroundColor: Colors.white24,
                    child: Icon(Icons.flight_land, color: Colors.white),
                  ),
                  SizedBox(width: 20),
                  FloatingActionButton.large(
                    heroTag: "action_btn",
                    onPressed: () {
                      _handleActionButtonPress();
                    },
                    backgroundColor: _getActionButtonColor(),
                    child: Icon(_getActionButtonIcon(), size: 36),
                  ),
                  SizedBox(width: 20),
                  // Camera Controls replacing RTH Button
                  _buildCameraControls(),
                ],
              ),
            ),
          ),
          // 5. Connection Status Bar (Top Overlay)
          Positioned(
            top: 8, // Adjusted to 8 as requested
            left: 0,
            right: 0,
            child: _buildConnectionPanel(),
          ),

          // 6. Camera Settings & Storage (Top Right / Top Left below Connection Bar)
          Positioned(
            top: 60,
            right: 16,
            child: _buildTopSettingsBar(),
          ),
        ],
      ),
    );
  }

  // --- Camera UI Helpers ---

  Widget _buildTopSettingsBar() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        // Storage Indicator
        InkWell(
          onTap: () {
            showDialog(
              context: context,
              builder: (ctx) => AlertDialog(
                title: Text("Storage Info"),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    LinearProgressIndicator(
                      value: _storageUsed / _storageTotal,
                      backgroundColor: Colors.grey,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.green),
                    ),
                    SizedBox(height: 10),
                    Text(
                        "Used: ${_storageUsed.toStringAsFixed(1)} GB / ${_storageTotal.toStringAsFixed(1)} GB"),
                    Text(
                        "Free: ${(_storageTotal - _storageUsed).toStringAsFixed(1)} GB"),
                  ],
                ),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: Text("Close"))
                ],
              ),
            );
          },
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.black54,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.sd_storage, color: Colors.white, size: 16),
                SizedBox(width: 4),
                Text(
                  "${(_storageTotal - _storageUsed).toStringAsFixed(1)} GB Free",
                  style: TextStyle(color: Colors.white, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: 8),

        // Resolution and Aspect Ratio
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Resolution
            PopupMenuButton<String>(
              initialValue: _resolution,
              onSelected: (val) {
                setState(() {
                  _resolution = val;
                });
              },
              itemBuilder: (context) => ['720p', '1080p', '2.7K', '4K']
                  .map((e) => PopupMenuItem(
                        value: e,
                        child: Text(e),
                      ))
                  .toList(),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                color: Colors.black45,
                child: Text(
                  "RES: $_resolution",
                  style: TextStyle(color: Colors.white, fontSize: 12),
                ),
              ),
            ),
            SizedBox(width: 8),

            // Aspect Ratio
            PopupMenuButton<String>(
              initialValue: _aspectRatio,
              onSelected: (val) {
                setState(() {
                  _aspectRatio = val;
                });
              },
              itemBuilder: (context) => ['16:9', '4:3', '1:1']
                  .map((e) => PopupMenuItem(
                        value: e,
                        child: Text(e),
                      ))
                  .toList(),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                color: Colors.black45,
                child: Text(
                  "SIZE: $_aspectRatio",
                  style: TextStyle(color: Colors.white, fontSize: 12),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCameraControls() {
    return Container(
      margin: EdgeInsets.only(bottom: 20),
      child: PopupMenuButton<String>(
        initialValue: _selectedMode,
        onSelected: (val) {
          setState(() {
            _selectedMode = val;
            if (_isRecording && val != 'Video') _isRecording = false;
          });
        },
        itemBuilder: (ctx) => [
          PopupMenuItem(
            value: 'Flight',
            child: Row(
              children: [
                Icon(Icons.flight_takeoff, color: Colors.black),
                SizedBox(width: 8),
                Text("Flight (Arm/Disarm)"),
              ],
            ),
          ),
          PopupMenuItem(
            value: 'Photo',
            child: Row(
              children: [
                Icon(Icons.camera_alt, color: Colors.black),
                SizedBox(width: 8),
                Text("Photo"),
              ],
            ),
          ),
          PopupMenuItem(
            value: 'Video',
            child: Row(
              children: [
                Icon(Icons.videocam, color: Colors.black),
                SizedBox(width: 8),
                Text("Video"),
              ],
            ),
          ),
          PopupMenuItem(
            value: 'Burst',
            child: Row(
              children: [
                Icon(Icons.burst_mode, color: Colors.black),
                SizedBox(width: 8),
                Text("Burst"),
              ],
            ),
          ),
          PopupMenuItem(
            value: 'Panorama',
            child: Row(
              children: [
                Icon(Icons.panorama_horizontal, color: Colors.black),
                SizedBox(width: 8),
                Text("Panorama"),
              ],
            ),
          ),
        ],
        // The Mode Icon
        child: Container(
          padding: EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.black54,
            shape: BoxShape.circle, // Match buttons
            border: Border.all(color: Colors.white54, width: 1),
          ),
          child: Icon(
            _getModeIcon(),
            color: Colors.white,
            size: 24,
          ),
        ),
      ),
    );
  }

  Future<void> _handleActionButtonPress() async {
    if (_selectedMode == 'Flight') {
      // Arm/Disarm Logic
      if (_telemetry.telemetryData.isArmed) {
        _telemetry.sendCommand("DISARM");
      } else {
        _telemetry.sendCommand("ARM");
      }
    } else if (_selectedMode == 'Video') {
      // Video Logic
      if (_cameraController == null ||
          !_cameraController!.value.isInitialized) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text("Camera not ready")));
        }
        return;
      }

      if (_isRecording) {
        // Stop Recording
        try {
          final file = await _cameraController!.stopVideoRecording();
          setState(() {
            _isRecording = false;
          });
          await _saveMediaFile(file, 'Video');
        } catch (e) {
          print(e);
        }
      } else {
        // Start Recording
        try {
          await _cameraController!.startVideoRecording();
          setState(() {
            _isRecording = true;
          });
        } catch (e) {
          print(e);
        }
      }
    } else {
      // Photo/Burst/Panorama Logic
      if (_cameraController == null ||
          !_cameraController!.value.isInitialized) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text("Camera not ready")));
        }
        return;
      }

      try {
        final image = await _cameraController!.takePicture();
        await _saveMediaFile(image, 'Photo');
      } catch (e) {
        print(e);
      }
    }
  }

  Future<void> _saveMediaFile(XFile file, String type) async {
    try {
      String? savePath;

      if (Platform.isWindows) {
        final userProfile = Platform.environment['USERPROFILE'];
        if (userProfile != null) {
          String folderName = type == 'Video' ? 'Videos' : 'Pictures';
          savePath = '$userProfile\\$folderName\\DroneCaptures';
        }
      }

      if (savePath == null) {
        // Fallback
        final directory = await getApplicationDocumentsDirectory();
        savePath = '${directory.path}/DroneCaptures';
      }

      final saveDir = Directory(savePath);
      if (!await saveDir.exists()) {
        await saveDir.create(recursive: true);
      }

      final fileName =
          '${type}_${DateTime.now().toIso8601String().replaceAll(':', '-').replaceAll('.', '-')}.${type == 'Video' ? 'mp4' : 'jpg'}';
      final newPath = '${saveDir.path}${Platform.pathSeparator}$fileName';

      await File(file.path).copy(newPath);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("$type saved to $newPath")),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error saving: $e")),
        );
      }
    }
  }

  Color _getActionButtonColor() {
    if (_selectedMode == 'Flight') {
      return _telemetry.telemetryData.isArmed ? Colors.red : Colors.green;
    } else if (_selectedMode == 'Video' && _isRecording) {
      return Colors.red; // Stop Recording
    } else {
      return Colors.white; // Shutter Button Color
    }
  }

  IconData _getActionButtonIcon() {
    if (_selectedMode == 'Flight') {
      return _telemetry.telemetryData.isArmed
          ? Icons.stop
          : Icons.power_settings_new;
    } else if (_selectedMode == 'Video') {
      return _isRecording ? Icons.stop_circle : Icons.videocam;
    } else {
      return _getModeIcon();
    }
  }

  IconData _getModeIcon() {
    switch (_selectedMode) {
      case 'Flight':
        return Icons.flight_takeoff;
      case 'Photo':
        return Icons.camera_alt;
      case 'Burst':
        return Icons.burst_mode;
      case 'Panorama':
        return Icons.panorama_horizontal;
      case 'Video':
      default:
        return Icons.videocam;
    }
  }

  Widget _buildConnectionStatus() {
    IconData icon;
    Color color;

    switch (_telemetry.state) {
      case TelemetryState.connected:
        icon = Icons.link;
        color = Colors.green;
        break;
      case TelemetryState.connecting:
        icon = Icons.hourglass_top;
        color = Colors.orange;
        break;
      case TelemetryState.error:
        icon = Icons.error;
        color = Colors.red;
        break;
      default:
        icon = Icons.link_off;
        color = Colors.grey;
    }
    return Icon(icon, color: color);
  }

  Widget _buildConnectionPanel() {
    // Only show simple status/disconnect, scanning is done in previous screen
    return Container(
      padding: EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      color: _telemetry.state == TelemetryState.connected
          ? Colors.transparent // Transparent when connected
          : Colors.red
              .withOpacity(0.3), // Semi-transparent red when disconnected
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (_telemetry.state != TelemetryState.connected) ...[
            Text("DISCONNECTED",
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold)),
            SizedBox(width: 10),
          ],
          if (_telemetry.state == TelemetryState.connected) ...[
            // When connected, maybe show nothing or just a small indicator?
            // User asked for "DISCONNECT" bar to be top and transparent.
            // Usually we only show the bar when disconnected or it has the disconnect button.
            // The disconnect button was requested to be moved/kept?
            // "make the DISCONNECTED bar make it top of screen and with transparent color"
            // I will keep the Disconnect button but make the background transparent.
          ],
          ElevatedButton(
            onPressed: _disconnect,
            child: Text("Disconnect"),
            style: ElevatedButton.styleFrom(
              backgroundColor: _telemetry.state == TelemetryState.connected
                  ? Colors.white24
                  : Colors.red,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBatteryIndicator() {
    final batteryLevel = _telemetry.telemetryData.batteryLevel;
    Color color = Colors.green;
    if (batteryLevel < 20)
      color = Colors.red;
    else if (batteryLevel < 50) color = Colors.orange;

    return Row(
      children: [
        Text("${batteryLevel.toInt()}%",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        SizedBox(width: 4),
        Icon(Icons.battery_std, color: color),
      ],
    );
  }

  Widget _buildTelemetryItem(String label, String value,
      {Color color = Colors.white}) {
    return Column(
      children: [
        Text(label,
            style: TextStyle(
                color: Colors.white54,
                fontSize: 10,
                fontWeight: FontWeight.bold)),
        Text(value,
            style: TextStyle(
                color: color,
                fontSize: 16,
                fontWeight: FontWeight.bold,
                fontFamily: 'Monospace')),
      ],
    );
  }
}
