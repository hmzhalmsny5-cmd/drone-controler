import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // Default values
  int _baudRate = 9600;
  int _updateRate = 10;
  int _failsafeTime = 5;

  bool _isLoading = true;

  final List<int> _baudRateOptions = [
    1200,
    2400,
    4800,
    9600,
    19200,
    38400,
    57600,
    115200
  ];

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _baudRate = prefs.getInt('baud_rate') ?? 9600;
      _updateRate = prefs.getInt('update_rate') ?? 10;
      _failsafeTime = prefs.getInt('failsafe_time') ?? 5;
      _isLoading = false;
    });
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('baud_rate', _baudRate);
    await prefs.setInt('update_rate', _updateRate);
    await prefs.setInt('failsafe_time', _failsafeTime);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Settings Saved Successfully'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(
          context, true); // Return true to indicate changes might need applying
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: const Color(0xFF0F3460),
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Colors.cyanAccent))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionTitle('E220 Configuration'),
                  const SizedBox(height: 16),
                  const Text('UART Baud Rate',
                      style: TextStyle(color: Colors.white70)),
                  const SizedBox(height: 8),
                  const SizedBox(height: 16),
                  _buildBaudRateDropdown(),
                  const SizedBox(height: 32),
                  _buildSectionTitle('Telemetry'),
                  const SizedBox(height: 16),
                  _buildUpdateRateSlider(),
                  const SizedBox(height: 32),
                  _buildSectionTitle('Safety'),
                  const SizedBox(height: 16),
                  _buildFailsafeTimeSlider(),
                  const SizedBox(height: 48),
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton(
                      onPressed: _saveSettings,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.cyanAccent,
                        foregroundColor: Colors.black87,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      child: const Text('SAVE SETTINGS'),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.bold,
        color: Colors.cyanAccent,
        letterSpacing: 1.0,
      ),
    );
  }

  Widget _buildBaudRateDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: _baudRate,
          isExpanded: true,
          dropdownColor: const Color(0xFF16213E),
          icon: const Icon(Icons.arrow_drop_down, color: Colors.cyanAccent),
          style: const TextStyle(color: Colors.white, fontSize: 16),
          items: _baudRateOptions.map((rate) {
            return DropdownMenuItem(
              value: rate,
              child: Text('$rate bps'),
            );
          }).toList(),
          onChanged: (val) {
            if (val != null) {
              setState(() {
                _baudRate = val;
              });
            }
          },
        ),
      ),
    );
  }

  Widget _buildUpdateRateSlider() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Update Rate', style: TextStyle(color: Colors.white)),
              Text('$_updateRate Hz',
                  style: const TextStyle(
                      color: Colors.cyanAccent, fontWeight: FontWeight.bold)),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: Colors.cyanAccent,
              inactiveTrackColor: Colors.white24,
              thumbColor: Colors.white,
              overlayColor: Colors.cyanAccent.withOpacity(0.2),
            ),
            child: Slider(
              value: _updateRate.toDouble(),
              min: 1,
              max: 50,
              divisions: 49,
              label: '$_updateRate Hz',
              onChanged: (val) {
                setState(() {
                  _updateRate = val.round();
                });
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFailsafeTimeSlider() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Failsafe Time',
                  style: TextStyle(color: Colors.white)),
              Text('$_failsafeTime s',
                  style: const TextStyle(
                      color: Colors.cyanAccent, fontWeight: FontWeight.bold)),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: Colors.redAccent,
              inactiveTrackColor: Colors.white24,
              thumbColor: Colors.white,
              overlayColor: Colors.redAccent.withOpacity(0.2),
            ),
            child: Slider(
              value: _failsafeTime.toDouble(),
              min: 1,
              max: 30,
              divisions: 29,
              label: '$_failsafeTime s',
              onChanged: (val) {
                setState(() {
                  _failsafeTime = val.round();
                });
              },
            ),
          ),
        ],
      ),
    );
  }
}
