import 'package:flutter/material.dart';

import '../models/note.dart';
import '../models/recipe.dart';
import '../screens/auth_gate.dart';
import '../screens/cooking_mode_screen.dart';
import '../screens/login_screen.dart';
import '../screens/main_shell.dart';
import '../screens/note_form_screen.dart';
import '../screens/notes_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/recipe_detail_screen.dart';
import '../screens/recipe_form_screen.dart';
import '../screens/register_screen.dart';
import '../widgets/auth_theme.dart';

class AppRoutes {
  static const String gate = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String home = '/home';
  static const String recipeForm = '/recipe-form';
  static const String noteForm = '/note-form';
  static const String notes = '/notes';
  static const String recipeDetail = '/recipe-detail';
  static const String cookingMode = '/cooking-mode';
  static const String editProfile = '/edit-profile';

  static Map<String, WidgetBuilder> get routes => {
    gate: (_) => const AuthGate(),
    login: (_) => const AuthTheme(child: LoginScreen()),
    register: (_) => const AuthTheme(child: RegisterScreen()),
    home: (_) => const MainShell(),
    notes: (_) => const NotesScreen(),
  };

  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case recipeForm:
        final recipe = settings.arguments;
        if (recipe != null && recipe is! Recipe) {
          return _invalidArguments(settings, 'form resep');
        }
        return MaterialPageRoute<bool>(
          settings: settings,
          builder: (_) => RecipeFormScreen(
            initialRecipe: recipe is Recipe ? recipe : null,
          ),
        );
      case noteForm:
        final arguments = settings.arguments;
        if (arguments != null && arguments is! NoteFormRouteArgs) {
          return _invalidArguments(settings, 'form catatan');
        }
        final args = arguments as NoteFormRouteArgs?;
        return MaterialPageRoute<bool>(
          settings: settings,
          builder: (_) => NoteFormScreen(
            note: args?.note,
            recipe: args?.recipe,
          ),
        );
      case recipeDetail:
        final recipe = settings.arguments;
        if (recipe is! Recipe) return _invalidArguments(settings, 'detail resep');
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => RecipeDetailScreen(recipe: recipe),
        );
      case cookingMode:
        final recipe = settings.arguments;
        if (recipe is! Recipe) return _invalidArguments(settings, 'Mode Memasak');
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => CookingModeScreen(recipe: recipe),
        );
      case editProfile:
        return MaterialPageRoute<bool>(
          settings: settings,
          builder: (_) => const EditProfileScreen(),
        );
      default:
        return null;
    }
  }

  static MaterialPageRoute<void> _invalidArguments(
    RouteSettings settings,
    String screenName,
  ) {
    return MaterialPageRoute<void>(
      settings: settings,
      builder: (_) => _InvalidRouteArgumentsScreen(screenName: screenName),
    );
  }
}

class NoteFormRouteArgs {
  const NoteFormRouteArgs({this.note, this.recipe});

  final Note? note;
  final Recipe? recipe;
}

class _InvalidRouteArgumentsScreen extends StatelessWidget {
  const _InvalidRouteArgumentsScreen({required this.screenName});

  final String screenName;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(screenName)),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Data untuk membuka halaman ini tidak tersedia. Kembali dan coba lagi.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
