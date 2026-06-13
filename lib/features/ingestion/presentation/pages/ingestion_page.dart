import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/local_storage/local_storage_service.dart';
import '../../data/models/text_document.dart';
import '../../../reading/presentation/reading_page.dart';
import '../../../reading/bloc/reading_engine_bloc.dart';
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
  List<TextDocument> _savedDocuments = [];
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _initStorage();
  }

  Future<void> _initStorage() async {
    await _storage.init();
    if (mounted) {
      setState(() {
        _ready = true;
      });
      _loadSavedDocuments();
    }
  }

  void _loadSavedDocuments() {
    if (!_ready) return;
    setState(() {
      _savedDocuments = _storage.getAllDocuments();
    });
  }

  Future<void> _pickFile(File file) async {
    final raw = await _service.extractTextFromFile(file);
    final paras = _service.ingestRaw(raw);
    setState(() {
      _paragraphs = paras;
      _controller.text = paras.join('\n\n');
    });

    if (paras.isNotEmpty) {
      // Avoid auto-opening if text indicates an error/instructions
      if (paras.length == 1 && 
          (paras.first.startsWith('Failed to extract') || 
           paras.first.startsWith('No selectable text') ||
           paras.first.contains('Please convert this file'))) {
        return;
      }
      _openReaderIfReady(paras);
    }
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

  void _openReaderIfReady(List<String> paragraphs, {String? documentId}) {
    if (paragraphs.isEmpty || !mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReadingPage(
          paragraphs: paragraphs,
          documentId: documentId,
        ),
      ),
    ).then((_) {
      _loadSavedDocuments(); // Refresh progress in library list
    });
  }

  void _loadDocumentIntoEditor(TextDocument doc) {
    final paras = _service.ingestRaw(doc.content);
    setState(() {
      _paragraphs = paras;
      _controller.text = doc.content;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Loaded "${doc.title}" into workspace')),
    );
  }

  Future<void> _deleteSavedDocument(String id) async {
    await _storage.deleteDocument(id);
    _loadSavedDocuments();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Document deleted')),
      );
    }
  }

  Future<void> _saveDocument() async {
    if (_paragraphs.isEmpty) return;
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    
    // Create a title from the first line or first few words
    final cleanFirstLine = _paragraphs.first.replaceAll(RegExp(r'\s+'), ' ').trim();
    final title = cleanFirstLine.split(' ').take(5).join(' ') + 
        (cleanFirstLine.split(' ').length > 5 ? '...' : '');

    final doc = TextDocument(
      id: id,
      title: title,
      content: _paragraphs.join('\n\n'),
    );
    await _storage.saveDocument(doc);
    _loadSavedDocuments();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Saved document: "$title"')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Fast Reader Studio',
          style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.5),
        ),
        elevation: 0,
        backgroundColor: Colors.transparent,
        actions: [
          BlocBuilder<ReadingEngineBloc, ReadingEngineState>(
            builder: (context, state) {
              return IconButton(
                icon: Icon(
                  state.isDarkMode ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                ),
                tooltip: 'Toggle Dark Mode',
                onPressed: () {
                  BlocProvider.of<ReadingEngineBloc>(context).add(
                    ToggleThemeEvent(!state.isDarkMode),
                  );
                },
              );
            },
          ),
        ],
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [theme.colorScheme.primary.withValues(alpha: 0.15), Colors.transparent],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
        ),
      ),
      body: _ready
          ? Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: CustomScrollView(
                slivers: [
                  // Action buttons header card
                  SliverToBoxAdapter(
                    child: Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5)),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          alignment: WrapAlignment.spaceEvenly,
                          children: [
                            FilePickerButton(onPicked: _pickFile),
                            ElevatedButton.icon(
                              icon: const Icon(Icons.paste),
                              label: const Text('Sanitize Paste'),
                              style: ElevatedButton.styleFrom(
                                elevation: 0,
                                backgroundColor: theme.colorScheme.secondaryContainer,
                                foregroundColor: theme.colorScheme.onSecondaryContainer,
                              ),
                              onPressed: _ingestPaste,
                            ),
                            ElevatedButton.icon(
                              icon: const Icon(Icons.save),
                              label: const Text('Save Document'),
                              style: ElevatedButton.styleFrom(
                                elevation: 0,
                                backgroundColor: theme.colorScheme.primaryContainer,
                                foregroundColor: theme.colorScheme.onPrimaryContainer,
                              ),
                              onPressed: _paragraphs.isEmpty ? null : _saveDocument,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 16)),

                  // Raw text editor and paragraph previews
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: 250,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            flex: 1,
                            child: TextField(
                              controller: _controller,
                              maxLines: null,
                              expands: true,
                              textAlignVertical: TextAlignVertical.top,
                              decoration: InputDecoration(
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                labelText: 'Raw Editor / Paste Text',
                                alignLabelWithHint: true,
                                hintText: 'Paste or pick a file to load text content here...',
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 1,
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: theme.colorScheme.outline.withValues(alpha: 0.3)),
                                color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.2),
                              ),
                              child: _paragraphs.isEmpty
                                  ? Center(
                                      child: Text(
                                        'Sanitized paragraphs preview',
                                        style: theme.textTheme.bodyMedium?.copyWith(
                                          color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                                        ),
                                      ),
                                    )
                                  : ListView.builder(
                                      padding: const EdgeInsets.all(12),
                                      itemCount: _paragraphs.length,
                                      itemBuilder: (context, i) {
                                        return Padding(
                                          padding: const EdgeInsets.symmetric(vertical: 6.0),
                                          child: Text(
                                            _paragraphs[i],
                                            style: theme.textTheme.bodyMedium?.copyWith(
                                              height: 1.4,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 24)),

                  // Saved Library Title
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 12.0),
                      child: Row(
                        children: [
                          Icon(Icons.library_books, color: theme.colorScheme.primary),
                          const SizedBox(width: 8),
                          Text(
                            'Saved Library',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Saved Library List
                  _savedDocuments.isEmpty
                      ? SliverToBoxAdapter(
                          child: Card(
                            elevation: 0,
                            color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.1),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.3)),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(32.0),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.auto_stories_outlined,
                                    size: 40,
                                    color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'No saved documents yet',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      : SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final doc = _savedDocuments[index];
                              
                              // Calculate basic statistics
                              final words = doc.content.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
                              final wordCount = words.length;
                              final paragraphs = doc.content.split('\n\n').where((p) => p.isNotEmpty).toList();
                              final paraCount = paragraphs.length;

                              // Retrieve progress
                              final readProgress = _storage.getProgress(doc.id);
                              final double progressPct = wordCount > 0 
                                  ? (readProgress / wordCount).clamp(0.0, 1.0) 
                                  : 0.0;

                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10.0),
                                child: Card(
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    side: BorderSide(
                                      color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
                                    ),
                                  ),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(12),
                                    onTap: () => _loadDocumentIntoEditor(doc),
                                    child: Padding(
                                      padding: const EdgeInsets.all(12.0),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.stretch,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      doc.title,
                                                      style: theme.textTheme.titleMedium?.copyWith(
                                                        fontWeight: FontWeight.bold,
                                                      ),
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Text(
                                                      '$wordCount words  •  $paraCount paragraphs',
                                                      style: theme.textTheme.bodySmall?.copyWith(
                                                        color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              IconButton(
                                                icon: const Icon(Icons.play_arrow_rounded, size: 28),
                                                color: theme.colorScheme.primary,
                                                tooltip: 'Read document',
                                                onPressed: () => _openReaderIfReady(paragraphs, documentId: doc.id),
                                              ),
                                              IconButton(
                                                icon: const Icon(Icons.delete_outline, size: 22),
                                                color: theme.colorScheme.error,
                                                tooltip: 'Delete',
                                                onPressed: () => _deleteSavedDocument(doc.id),
                                              ),
                                            ],
                                          ),
                                          if (progressPct > 0.0) ...[
                                            const SizedBox(height: 8),
                                            ClipRRect(
                                              borderRadius: BorderRadius.circular(4),
                                              child: LinearProgressIndicator(
                                                value: progressPct,
                                                backgroundColor: theme.colorScheme.surfaceContainerHighest,
                                                color: theme.colorScheme.primary,
                                                minHeight: 4,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Align(
                                              alignment: Alignment.centerRight,
                                              child: Text(
                                                '${(progressPct * 100).toInt()}% completed',
                                                style: theme.textTheme.bodySmall?.copyWith(
                                                  fontSize: 10,
                                                  color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                            childCount: _savedDocuments.length,
                          ),
                        ),
                ],
              ),
            )
          : const Center(child: CircularProgressIndicator()),
    );
  }
}
