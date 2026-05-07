import 'package:dronecontroller/screens/admin/map_screen.dart';
import 'package:dronecontroller/screens/control_screen.dart';
import 'package:flutter/material.dart';
import 'package:dronecontroller/screens/connection_screen.dart';

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Drone Control',
      theme: ThemeData(
        primarySwatch: Colors.deepPurple,
      ),
      home: ConnectionScreen(),
      routes: {
        // '/login': (context) => LoginPage(),
        // '/adminDashboard': (context) => AdminDashboard(
        //       adminName: '',
        //     ),
        // '/addStation': (context) => AddStationScreen(
        //       adminName: '',
        //     ),
        // Add other routes here
      },
    );
  }
}
