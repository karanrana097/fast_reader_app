import 'package:flutter/material.dart';
import 'features/ingestion/presentation/pages/ingestion_page.dart';
import 'features/ingestion/data/local_storage/local_storage_service.dart';
import 'features/reading/presentation/reading_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = LocalStorageService();
  await storage.init();
  runApp(MyApp(storage: storage));
}

class MyApp extends StatelessWidget {
  final LocalStorageService storage;
  const MyApp({super.key, required this.storage});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fast Reader',
      theme: ThemeData(useMaterial3: true),
      home: HomeScreen(storage: storage),
    );
  }
}

class HomeScreen extends StatelessWidget {
  final LocalStorageService storage;
  const HomeScreen({super.key, required this.storage});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Fast Reader')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ElevatedButton(
              child: const Text('Import / Paste Text'),
              onPressed: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const IngestionPage())),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              child: const Text('Open First Saved Document'),
              onPressed: () {
                final docs = storage.getAllDocuments();
                if (docs.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('No saved documents')),
                  );
                  return;
                }
                final doc = docs.first;
                final paragraphs = doc.content.split('\n\n');
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ReadingPage(paragraphs: paragraphs),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
