import 'package:hive_flutter/hive_flutter.dart';
import '../models/text_document.dart';

class LocalStorageService {
  static final LocalStorageService _instance = LocalStorageService._();
  factory LocalStorageService() => _instance;

  LocalStorageService._();

  late Box _box;

  Future<void> init() async {
    await Hive.initFlutter();
    if (!Hive.isAdapterRegistered(0)) Hive.registerAdapter(TextDocumentAdapter());
    _box = await Hive.openBox('documents');
  }

  Future<void> saveDocument(TextDocument doc) async {
    await _box.put(doc.id, doc);
  }

  List<TextDocument> getAllDocuments() {
    return _box.values.cast<TextDocument>().toList();
  }

  Future<void> deleteDocument(String id) async {
    await _box.delete(id);
  }
}
