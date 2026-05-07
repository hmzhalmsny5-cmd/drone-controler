import 'package:flutter/material.dart';
import 'package:dronecontroller/screens/control_screen.dart';
import 'package:usb_serial/usb_serial.dart';
import '../services/telemetry_service.dart';
import 'settings_screen.dart';

class ConnectionScreen extends StatefulWidget {
  const ConnectionScreen({super.key});

  @override
  State<ConnectionScreen> createState() => _ConnectionScreenState();
}

class _ConnectionScreenState extends State<ConnectionScreen>
    with SingleTickerProviderStateMixin {
  final TelemetryService _telemetry = TelemetryService();
  UsbDevice? _selectedDevice;
  bool _isScanning = false;
  String _statusMessage = "Select a USB Device to Connect";

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
    );

    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.5), end: Offset.zero).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutCubic),
    );

    _animationController.forward();
    _scanDevices(); // Auto scan on load
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _scanDevices() async {
    setState(() {
      _isScanning = true;
      _statusMessage = "Scanning for devices...";
    });

    await _telemetry.scanDevices();

    setState(() {
      _isScanning = false;
      if (_telemetry.availableDevices.isNotEmpty) {
        _selectedDevice = _telemetry.availableDevices.first;
        _statusMessage =
            "Found ${_telemetry.availableDevices.length} device(s).";
      } else {
        _selectedDevice = null;
        _statusMessage = "No devices found. Check OTG connection.";
      }
    });
  }

  Future<void> _connect() async {
    if (_selectedDevice == null) return;

    setState(() {
      _statusMessage = "Connecting to ${_selectedDevice!.productName}...";
    });

    await _telemetry.connect(_selectedDevice!);

    if (_telemetry.state == TelemetryState.connected ||
        // Allow proceeding if still connecting but port open (depends on handshake speed)
        _telemetry.state == TelemetryState.connecting) {
      // Wait briefly for handshake if needed, or just proceed and let ControlScreen handle status
      if (_telemetry.state != TelemetryState.connected) {
        // Optional: wait a bit more or check logs
      }

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (context) => const DroneControlScreen(operatorId: 1),
        ),
      );
      setState(() {
        _statusMessage = "Connection failed. Try again.";
      });
    }
  }

  Future<void> _connectSimulation() async {
    setState(() {
      _statusMessage = "Starting simulation...";
    });

    await _telemetry.connectSimulation();

    if (_telemetry.state == TelemetryState.connected) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (context) => const DroneControlScreen(operatorId: 1),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF1A1A2E), // Dark Blue/Black
              Color(0xFF16213E), // Slightly lighter
              Color(0xFF0F3460), // Deep Blue
            ],
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Settings Button
                    Align(
                      alignment: Alignment.topRight,
                      child: IconButton(
                        icon: const Icon(Icons.settings,
                            color: Colors.cyanAccent),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const SettingsScreen(),
                            ),
                          ).then((_) {
                            // Reload settings if needed, or just let service handle it next time
                          });
                        },
                      ),
                    ),
                    // Icon or Logo
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.05),
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: Colors.cyanAccent.withOpacity(0.5),
                            width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.cyanAccent.withOpacity(0.2),
                            blurRadius: 20,
                            spreadRadius: 5,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons
                            .airplanemode_active, // Changed to drone/plane icon
                        size: 64,
                        color: Colors.cyanAccent,
                      ),
                    ),
                    const SizedBox(height: 30),
                    const Text(
                      'Drone Connection',
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _statusMessage,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.white.withOpacity(0.6),
                      ),
                    ),
                    const SizedBox(height: 50),

                    // USB Device Selection Row
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(
                                  color: Colors.white.withOpacity(0.1)),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<UsbDevice>(
                                value: _selectedDevice,
                                isExpanded: true,
                                dropdownColor: const Color(0xFF16213E),
                                icon: const Icon(Icons.arrow_drop_down,
                                    color: Colors.cyanAccent),
                                style: const TextStyle(color: Colors.white),
                                hint: Text(
                                  _telemetry.availableDevices.isEmpty
                                      ? "No devices found"
                                      : "Select USB Device",
                                  style: const TextStyle(color: Colors.white54),
                                ),
                                // Ensure items is never null, if empty we rely on hint
                                items:
                                    _telemetry.availableDevices.map((device) {
                                  return DropdownMenuItem(
                                    value: device,
                                    child: Text(
                                        device.productName ?? "Unknown Device",
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold)),
                                  );
                                }).toList(),
                                onChanged: _telemetry.availableDevices.isEmpty
                                    ? null // Disable if empty
                                    : (val) {
                                        setState(() {
                                          _selectedDevice = val;
                                        });
                                      },
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        // Scan Button (Icon Only)
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: IconButton(
                            onPressed: _isScanning ? null : _scanDevices,
                            icon: _isScanning
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2, color: Colors.white))
                                : const Icon(Icons.refresh,
                                    color: Colors.cyanAccent),
                            tooltip: "Scan for Devices",
                            padding: const EdgeInsets.all(16),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 40),

                    // Connect Button (Centered and Full Width)
                    SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: ElevatedButton(
                        onPressed: _selectedDevice != null ? _connect : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.cyanAccent,
                          foregroundColor: Colors.black87,
                          elevation: 10,
                          shadowColor: Colors.cyanAccent.withOpacity(0.4),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        child: const Text('CONNECT'),
                      ),
                    ),

                    if (Theme.of(context).platform !=
                        TargetPlatform.android) ...[
                      const SizedBox(height: 16),
                      TextButton(
                        onPressed: _connectSimulation,
                        child: const Text(
                          "Enter Simulation Mode (Windows/Web)",
                          style: TextStyle(color: Colors.cyanAccent),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
