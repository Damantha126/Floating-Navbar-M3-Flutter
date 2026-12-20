import 'package:flutter/material.dart';

class HomePage extends StatelessWidget {
  final void Function(int) onNavigate;
  final ScrollController controller;
  const HomePage({
    super.key,
    required this.onNavigate,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        controller: controller,
        child: Column(
          children: [Container(height: 2000, color: const Color(0xFFE3F2FD))],
        ),
      ),
    );
  }
}
