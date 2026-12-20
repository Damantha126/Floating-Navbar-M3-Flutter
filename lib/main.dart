import './utility.dart';
import 'package:flutter/material.dart';
import './navigation/main_navigation.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: themeData(),
      builder: (context, child) {
        return Stack(
          children: [
            child!,
            Positioned(
              top: 38,
              right: -60,
              height: 40,
              child: Transform.rotate(
                angle: 0.78,
                child: Material(
                  color: Colors.black,
                  child: Container(
                    color: Colors.red.withValues(alpha: 0.9),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 38,
                      vertical: 4,
                    ),
                    child: TextButton.icon(
                      onPressed: launchGitHub,
                      icon: const FaIcon(FontAwesomeIcons.github, size: 20),
                      label: const Text("@Damantha126"),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
      home: const MainNavigationScreen(),
    );
  }
}
