import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../screens/auth/login_screen.dart';

/// Redirects unauthenticated users to LoginScreen before restricted actions.
Future<bool> requireSignIn(
  BuildContext context, {
  String reason = 'Please sign in or sign up to continue.',
}) async {
  final auth = Provider.of<AuthProvider>(context, listen: false);
  if (auth.isAuthenticated) return true;

  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(reason),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );

  await Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const LoginScreen()),
  );
  return auth.isAuthenticated;
}
