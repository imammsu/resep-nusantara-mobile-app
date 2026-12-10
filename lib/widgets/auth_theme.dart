import 'package:flutter/material.dart';

import '../config/app_theme.dart';

class AuthTheme extends StatelessWidget {
  const AuthTheme({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Theme(data: AppTheme.light, child: child);
  }
}
