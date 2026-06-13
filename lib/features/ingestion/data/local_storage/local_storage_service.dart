import 'package:hive_flutter/hive_flutter.dart';
import '../models/text_document.dart';

class LocalStorageService {
  static final LocalStorageService _instance = LocalStorageService._();
  factory LocalStorageService() => _instance;

  LocalStorageService._();

  late Box _box;
  late Box<int> _progressBox;
  bool _initialized = false;

  Future<void> init({String? testPath}) async {
    if (_initialized) return;
    if (testPath != null) {
      Hive.init(testPath);
    } else {
      await Hive.initFlutter();
    }
    if (!Hive.isAdapterRegistered(0)) Hive.registerAdapter(TextDocumentAdapter());
    _box = await Hive.openBox('documents');
    _progressBox = await Hive.openBox<int>('progress');
    _initialized = true;
  }

  Future<void> saveDocument(TextDocument doc) async {
    await _box.put(doc.id, doc);
  }

  List<TextDocument> getAllDocuments() {
    return _box.values.cast<TextDocument>().toList();
  }

  Future<void> deleteDocument(String id) async {
    await _box.delete(id);
    await _progressBox.delete(id);
  }

  Future<void> saveProgress(String docId, int index) async {
    await _progressBox.put(docId, index);
  }

  int getProgress(String docId) {
    return _progressBox.get(docId, defaultValue: 0) ?? 0;
  }
}
