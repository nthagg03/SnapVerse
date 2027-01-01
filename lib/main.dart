import 'package:flutter/material.dart';

import 'core/theme/dark_theme.dart';
import 'routes/app_routes.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  runApp(const SnapVerseApp());
}

class SnapVerseApp extends StatelessWidget {
  const SnapVerseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SnapVerse',
      debugShowCheckedModeBanner: false,
      theme: DarkTheme.themeData,
      initialRoute: AppRoutes.splash,
      onGenerateRoute: AppRoutes.generateRoute,
    );
  }
}