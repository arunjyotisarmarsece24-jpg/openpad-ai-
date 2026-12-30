import 'package:flutter/material.dart';
import 'screens/pad_screen.dart';

void main() {
  runApp(const OpenPadApp());
}

class OpenPadApp extends StatelessWidget {
  const OpenPadApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'OpenPad AI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const PadScreen(),
    );
  }
}
