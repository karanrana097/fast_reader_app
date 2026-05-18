import 'package:flutter/material.dart';
import 'features/ingestion/presentation/pages/ingestion_page.dart';
import 'features/ingestion/data/local_storage/local_storage_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = LocalStorageService();
  await storage.init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fast Reader',
      theme: ThemeData(useMaterial3: true),
      home: const IngestionPage(),
    );
  }
}
