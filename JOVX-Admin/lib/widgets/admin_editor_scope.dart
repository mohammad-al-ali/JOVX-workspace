import 'package:flutter/material.dart';

/// Keeps editor controllers alive through the route's closing animation.
/// A route's result completes before its widget subtree is disposed.
class AdminEditorScope extends StatefulWidget {
  final List<TextEditingController> controllers;
  final Widget child;
  const AdminEditorScope({super.key, required this.controllers, required this.child});

  @override
  State<AdminEditorScope> createState() => _AdminEditorScopeState();
}

class _AdminEditorScopeState extends State<AdminEditorScope> {
  @override
  void dispose() {
    for (final controller in widget.controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
