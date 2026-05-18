import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/reading_engine_bloc.dart';

class ReadingPage extends StatefulWidget {
  final List<String> paragraphs;
  const ReadingPage({super.key, required this.paragraphs});

  @override
  State<ReadingPage> createState() => _ReadingPageState();
}

class _ReadingPageState extends State<ReadingPage> {
  late final ReadingEngineBloc _bloc;
  final ScrollController _scrollController = ScrollController();
  final List<GlobalKey> _paraKeys = [];

  @override
  void initState() {
    super.initState();
    _bloc = ReadingEngineBloc();
    _bloc.add(LoadDocumentEvent(widget.paragraphs));
    _paraKeys.addAll(
      List.generate(widget.paragraphs.length, (_) => GlobalKey()),
    );
  }

  @override
  void dispose() {
    _bloc.close();
    _scrollController.dispose();
    super.dispose();
  }

  void _ensureParagraphVisible(int paraIndex) {
    final key = _paraKeys[paraIndex];
    final ctx = key.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      duration: const Duration(milliseconds: 300),
      alignment: 0.5,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _bloc,
      child: Scaffold(
        appBar: AppBar(title: const Text('Reader')),
        body: BlocListener<ReadingEngineBloc, ReadingEngineState>(
          listener: (context, state) {
            _ensureParagraphVisible(state.currentParagraphIndex);
          },
          child: BlocBuilder<ReadingEngineBloc, ReadingEngineState>(
            builder: (context, state) {
              return ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(16),
                itemCount: widget.paragraphs.length,
                itemBuilder: (context, index) {
                  final paragraph = widget.paragraphs[index];
                  final start = state.paragraphStartIndices.length > index
                      ? state.paragraphStartIndices[index]
                      : 0;
                  final isActiveParagraph =
                      index == state.currentParagraphIndex;
                  if (!isActiveParagraph) {
                    // static rendering
                    return Container(
                      key: _paraKeys[index],
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(paragraph),
                    );
                  }

                  // active paragraph: split into words and highlight active word
                  final words = paragraph.split(RegExp(r"\s+"));
                  final paraStart = start;
                  final activeWordInPara = state.currentWordIndex - paraStart;

                  final spans = <TextSpan>[];
                  for (var i = 0; i < words.length; i++) {
                    final isActive = i == activeWordInPara;
                    spans.add(
                      TextSpan(
                        text: words[i],
                        style: TextStyle(
                          backgroundColor: isActive
                              ? Colors.orangeAccent
                              : Colors.transparent,
                          color: isActive ? Colors.black : Colors.black87,
                          fontWeight: isActive
                              ? FontWeight.bold
                              : FontWeight.normal,
                          fontSize: 20,
                        ),
                      ),
                    );
                    if (i != words.length - 1)
                      spans.add(const TextSpan(text: ' '));
                  }

                  return Container(
                    key: _paraKeys[index],
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: RichText(
                      text: TextSpan(
                        style: const TextStyle(
                          color: Colors.black,
                          fontSize: 18,
                        ),
                        children: spans,
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
        bottomNavigationBar: _buildControls(),
      ),
    );
  }

  Widget _buildControls() {
    return BlocBuilder<ReadingEngineBloc, ReadingEngineState>(
      builder: (context, state) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(state.isPlaying ? Icons.pause : Icons.play_arrow),
                  onPressed: () {
                    if (state.isPlaying) {
                      _bloc.add(PauseEvent());
                    } else {
                      _bloc.add(PlayEvent());
                    }
                  },
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Slider(
                    min: 150,
                    max: 1000,
                    value: state.wpm.toDouble(),
                    onChanged: (v) => _bloc.add(SetWpmEvent(v.toInt())),
                  ),
                ),
                const SizedBox(width: 8),
                Text('${state.wpm} WPM'),
              ],
            ),
          ),
        );
      },
    );
  }
}
