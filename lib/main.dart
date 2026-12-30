// lib/main.dart
import 'package:flutter/material.dart';
import 'package:sakina_app/app/app.dart';
import 'package:sakina_app/app/app_bootstrap.dart';

Future<void> main() async {
  await AppBootstrap.initialize();
  runApp(const SakinaApp());
}
