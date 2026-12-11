import 'package:flutter/material.dart';
import 'app/app.dart';
import 'core/services/storage_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storageService = await StorageService.init();
  runApp(PharmacyApp(storageService: storageService));
}
