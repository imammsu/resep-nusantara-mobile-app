import 'package:flutter/widgets.dart';

import '../screens/auth_gate.dart';
import '../screens/login_screen.dart';
import '../screens/main_shell.dart';
import '../screens/note_form_screen.dart';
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
  // TODO (B): '/recipe-detail', '/cooking-mode', '/edit-profile'

  static Map<String, WidgetBuilder> get routes => {
    gate: (_) => const AuthGate(),
    login: (_) => const AuthTheme(child: LoginScreen()),
    register: (_) => const AuthTheme(child: RegisterScreen()),
    home: (_) => const MainShell(),
    recipeForm: (_) => const RecipeFormScreen(),
    noteForm: (_) => const NoteFormScreen(),
  };
}
