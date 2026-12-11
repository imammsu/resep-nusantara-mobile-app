import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';

import 'config/app_theme.dart';
import 'config/routes.dart';
import 'firebase_options.dart'; // dibuat otomatis oleh `flutterfire configure`
import 'providers/auth_provider.dart';
import 'providers/favorite_provider.dart';
import 'providers/note_provider.dart';
import 'providers/recipe_provider.dart';
import 'providers/theme_provider.dart';
import 'repositories/data_sources.dart';
import 'repositories/favorite_repository.dart';
import 'repositories/note_repository.dart';
import 'repositories/recipe_repository.dart';
import 'services/auth_service.dart';
import 'services/firestore_service.dart';
import 'services/local_db_service.dart';
import 'services/recipe_api_service.dart';
import 'services/theme_preferences_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');
  final localDb = LocalDbService();
  try {
    await localDb.init();
  } catch (error) {
    debugPrint('Cache lokal tidak tersedia: $error');
  }
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  final themeProvider = ThemeProvider(ThemePreferencesService());
  await themeProvider.load();
  runApp(ResepNusantaraApp(localDb: localDb, themeProvider: themeProvider));
}

class ResepNusantaraApp extends StatelessWidget {
  const ResepNusantaraApp({
    required this.localDb,
    required this.themeProvider,
    super.key,
  });

  final LocalDbService localDb;
  final ThemeProvider themeProvider;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<LocalDbService>.value(value: localDb),
        Provider<RecipeRemoteDataSource>(create: (_) => RecipeApiService()),
        Provider<CommunityDataSource>(create: (_) => FirestoreService()),
        Provider<RecipeRepository>(
          create: (context) => RecipeRepository(
            api: context.read<RecipeRemoteDataSource>(),
            firestore: context.read<CommunityDataSource>(),
            cache: localDb,
          ),
        ),
        Provider<FavoriteRepository>(
          create: (context) => FavoriteRepository(
            firestore: context.read<CommunityDataSource>(),
            cache: localDb,
          ),
        ),
        Provider<NoteRepository>(
          create: (context) =>
              NoteRepository(firestore: context.read<CommunityDataSource>()),
        ),
        ChangeNotifierProvider<ThemeProvider>.value(value: themeProvider),
        ChangeNotifierProvider(create: (_) => AuthProvider(AuthService())),
        ChangeNotifierProxyProvider<AuthProvider, RecipeProvider>(
          create: (context) => RecipeProvider(context.read<RecipeRepository>()),
          update: (_, auth, provider) {
            final value = provider;
            if (value == null) {
              throw StateError('RecipeProvider belum tersedia.');
            }
            value.setUser(uid: auth.user?.uid, ownerName: auth.profile?.nama);
            return value;
          },
        ),
        ChangeNotifierProxyProvider<AuthProvider, FavoriteProvider>(
          create: (context) =>
              FavoriteProvider(context.read<FavoriteRepository>()),
          update: (_, auth, provider) {
            final value = provider;
            if (value == null) {
              throw StateError('FavoriteProvider belum tersedia.');
            }
            value.setUid(auth.user?.uid);
            return value;
          },
        ),
        ChangeNotifierProxyProvider<AuthProvider, NoteProvider>(
          create: (context) => NoteProvider(context.read<NoteRepository>()),
          update: (_, auth, provider) {
            final value = provider;
            if (value == null) {
              throw StateError('NoteProvider belum tersedia.');
            }
            value.setUid(auth.user?.uid);
            return value;
          },
        ),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, theme, _) => MaterialApp(
          title: 'Resep Nusantara',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: theme.themeMode,
          initialRoute: AppRoutes.gate,
          routes: AppRoutes.routes,
          onGenerateRoute: AppRoutes.onGenerateRoute,
        ),
      ),
    );
  }
}
