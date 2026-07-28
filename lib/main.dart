import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mysphere/app/app.dart';
import 'package:mysphere/core/data/hive_boxes.dart';
import 'package:mysphere/core/firebase/firebase_bootstrap.dart';
import 'package:mysphere/features/settings/presentation/providers/app_settings_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await bootstrapFirebase();
  final prefs = await SharedPreferences.getInstance();
  await HiveBoxes.init();

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const MySphereApp(),
    ),
  );
}
