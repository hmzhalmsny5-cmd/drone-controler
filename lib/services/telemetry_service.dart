import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:usb_serial/usb_serial.dart';
import '../models/telemetry_data.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum TelemetryState {
  disconnected,
  scanning,
  connecting,
  connected,
  error,
}

class TelemetryService extends ChangeNotifier {
  static final TelemetryService _instance = TelemetryService._internal();

  factory TelemetryService() {
    return _instance;
  }

  TelemetryService._internal();

  UsbPort? _port;
  StreamSubscription<Uint8List>? _subscription;
  TelemetryState _state = TelemetryState.disconnected;
  List<UsbDevice> _availableDevices = [];
  String _lastLog = "";
  TelemetryData _currentTelemetry = TelemetryData.initial();

  TelemetryState get state => _state;
  List<UsbDevice> get availableDevices => _availableDevices;
  String get lastLog => _lastLog;
  TelemetryData get telemetryData => _currentTelemetry;

  bool _isSimulation = false;
  Timer? _simulationTimer;
  double _simAltitude = 0.0;
  double _simSpeed = 0.0;
  bool _simArmed = false;

  int _baudRate = 9600;

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _baudRate = prefs.getInt('baud_rate') ?? 9600;
  }

  void _log(String message) {
    _lastLog = message;
    notifyListeners();
    print("[TelemetryService] $message");
  }

  void _setState(TelemetryState newState) {
    _state = newState;
    notifyListeners();
  }

  Future<void> scanDevices() async {
    _setState(TelemetryState.scanning);
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        _availableDevices = await UsbSerial.listDevices();
        _log("Found ${_availableDevices.length} devices.");
      } else {
        _log("Scanning not supported on this platform. Use Simulation.");
        _availableDevices = [];
      }
      _setState(TelemetryState.disconnected);
    } catch (e) {
      _log("Error scanning: $e");
      _setState(TelemetryState.error);
    }
  }

  Future<void> connect(UsbDevice device) async {
    _setState(TelemetryState.connecting);
    await _loadSettings();
    try {
      _port = await device.create();
      if (_port == null) {
        throw Exception("Failed to open port.");
      }

      bool openResult = await _port!.open();
      if (!openResult) {
        throw Exception("Failed to open port communication.");
      }

      await _port!.setDTR(true);
      await _port!.setRTS(true);
      await _port!.setPortParameters(
        _baudRate, // Baud rate from settings
        UsbPort.DATABITS_8,
        UsbPort.STOPBITS_1,
        UsbPort.PARITY_NONE,
      );

      _subscription = _port!.inputStream!.listen((Uint8List data) {
        String dataStr = String.fromCharCodes(data).trim();
        _log("Received: $dataStr");

        // Handle ACK response for connection handshake
        if (dataStr == "ACK") {
          _setState(TelemetryState.connected);
          _log("Handshake Successful! Connected.");
        }
        // Handle telemetry data packets
        else if (dataStr.startsWith('TELEM,')) {
          _parseTelemetryData(dataStr);
        }
      });

      _log("Port opened. Sending CONNECT...");
      await sendCommand("CONNECT");

      // Wait for ACK is handled in the listener above.
    } catch (e) {
      _log("Connection failed: $e");
      await disconnect();
      _setState(TelemetryState.error);
    }
  }

  Future<void> connectSimulation() async {
    _setState(TelemetryState.connecting);
    await Future.delayed(Duration(seconds: 1));
    _isSimulation = true;
    _setState(TelemetryState.connected);
    _log("Connected to Simulation Mode.");

    // Start simulation loop
    _simulationTimer = Timer.periodic(Duration(milliseconds: 500), (timer) {
      _updateSimulation();
    });
  }

  void _updateSimulation() {
    if (_simArmed) {
      _simAltitude += 0.1;
      _simSpeed = 5.0;
    } else {
      _simAltitude = 0.0;
      _simSpeed = 0.0;
    }

    // Create fake telemetry string
    // Format: TELEM,ALT,SPD,BAT,MODE,ARMED (1=ARMED, 0=DISARMED)
    String mode = _simArmed ? "FLY" : "IDLE";
    int armedInt = _simArmed ? 1 : 0;
    String fakeData =
        "TELEM,${_simAltitude.toStringAsFixed(1)},${_simSpeed.toStringAsFixed(1)},85,$mode,$armedInt";

    _parseTelemetryData(fakeData);
  }

  Future<void> sendCommand(String command) async {
    if (_isSimulation) {
      _log("Simulated Send: $command");
      if (command == "ARM") {
        _simArmed = true;
        _log("Drone ARMED (Simulated)");
      } else if (command == "DISARM") {
        _simArmed = false;
        _log("Drone DISARMED (Simulated)");
      }
      return;
    }

    if (_port != null) {
      String data = "$command\n"; // Add newline for C parser
      await _port!.write(Uint8List.fromList(data.codeUnits));
      _log("Sent: $command");
    }
  }

  void _parseTelemetryData(String data) {
    try {
      _currentTelemetry = TelemetryData.fromString(data);
      notifyListeners(); // Notify UI to update
      _log("Telemetry updated: ${_currentTelemetry.toString()}");
    } catch (e) {
      _log("Failed to parse telemetry: $e");
    }
  }

  Future<void> disconnect() async {
    if (_isSimulation) {
      _isSimulation = false;
      _simulationTimer?.cancel();
      _simulationTimer = null;
      _simArmed = false;
      _simAltitude = 0.0;
      _setState(TelemetryState.disconnected);
      _log("Disconnected from Simulation.");
      return;
    }

    if (_subscription != null) {
      _subscription!.cancel();
      _subscription = null;
    }
    if (_port != null) {
      await _port!.close();
      _port = null;
    }
    _setState(TelemetryState.disconnected);
    _log("Disconnected.");
  }
}
