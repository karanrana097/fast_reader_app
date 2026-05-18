import 'dart:io';

import 'package:flutter/material.dart';
import '../../data/local_storage/local_storage_service.dart';
import '../../data/models/text_document.dart';
import '../../../reading/presentation/reading_page.dart';
import '../../services/text_ingestion_service.dart';
import '../widgets/file_picker_button.dart';

class IngestionPage extends StatefulWidget {
  const IngestionPage({super.key});

  @override
  State<IngestionPage> createState() => _IngestionPageState();
}

class _IngestionPageState extends State<IngestionPage> {
  final _controller = TextEditingController();
  final _service = TextIngestionService();
  final _storage = LocalStorageService();
  List<String> _paragraphs = [];
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _initStorage();
  }

  Future<void> _initStorage() async {
    await _storage.init();
    setState(() => _ready = true);
  }

  Future<void> _pickFile(File file) async {
    final raw = await _service.extractTextFromFile(file);
    final paras = _service.ingestRaw(raw);
    setState(() {
      _paragraphs = paras;
      _controller.text = paras.join('\n\n');
    });
    _openReaderIfReady(paras);
  }

  void _ingestPaste() {
    final raw = _controller.text;
    final paras = _service.ingestRaw(raw);
    setState(() {
      _paragraphs = paras;
      _controller.text = paras.join('\n\n');
    });
    _openReaderIfReady(paras);
  }

  void _openReaderIfReady(List<String> paragraphs) {
    if (paragraphs.isEmpty || !mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ReadingPage(paragraphs: paragraphs)),
    );
  }

  Future<void> _saveDocument() async {
    if (_paragraphs.isEmpty) return;
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final title = _paragraphs.first.split(' ').take(6).join(' ');
    final doc = TextDocument(
      id: id,
      title: title,
      content: _paragraphs.join('\n\n'),
    );
    await _storage.saveDocument(doc);
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Saved document')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Import / Paste Text')),
      body: _ready
          ? Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      FilePickerButton(onPicked: _pickFile),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.paste),
                        label: const Text('Sanitize Paste'),
                        onPressed: _ingestPaste,
                      ),
                      const Spacer(),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.save),
                        label: const Text('Save'),
                        onPressed: _saveDocument,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: Row(
                      children: [
                        Expanded(
                          flex: 1,
                          child: TextField(
                            controller: _controller,
                            maxLines: null,
                            decoration: const InputDecoration(
                              border: OutlineInputBorder(),
                              labelText: 'Raw / cleaned text',
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 1,
                          child: Container(
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            child: ListView.builder(
                              padding: const EdgeInsets.all(8),
                              itemCount: _paragraphs.length,
                              itemBuilder: (context, i) {
                                return Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8.0,
                                  ),
                                  child: Text(_paragraphs[i]),
                                );
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          : const Center(child: CircularProgressIndicator()),
    );
  }
}
