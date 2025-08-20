import 'package:flutter/material.dart';
import 'package:app_weather/Pages/splash.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: const SplashScreen(),
      theme: ThemeData(
        textTheme: const TextTheme(
          bodyMedium: TextStyle(color: Colors.black),
          headlineSmall: TextStyle(fontSize: 35, fontWeight: FontWeight.bold),
          titleLarge: TextStyle(fontSize: 30),
          bodySmall: TextStyle(fontSize: 14),
          labelLarge: TextStyle(fontSize: 22),
        ),
      ),
    );
  }
}