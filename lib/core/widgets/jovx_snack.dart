import 'package:flutter/material.dart';

/// Shows a plain text snack bar with the theme's snack bar styling.
void showJovxSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}
