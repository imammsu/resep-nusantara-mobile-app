import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'config/app_theme.dart';
import 'config/routes.dart';
import 'firebase_options.dart'; // dibuat otomatis oleh `flutterfire configure`
import 'providers/auth_provider.dart';
import 'services/auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const ResepNusantaraApp());
}

class ResepNusantaraApp extends StatelessWidget {
  const ResepNusantaraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider(AuthService())),
        // TODO (C): RecipeProvider, FavoriteProvider, NoteProvider, SettingsProvider
      ],
      child: MaterialApp(
        title: 'Resep Nusantara',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.system, // TODO (C): ikuti SettingsProvider
        initialRoute: AppRoutes.gate,
        routes: AppRoutes.routes,
      ),
    );
  }
}
