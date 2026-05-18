import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/reading_engine_bloc.dart';
import 'widgets/focus_reader_view.dart';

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
      child: BlocBuilder<ReadingEngineBloc, ReadingEngineState>(
        builder: (context, state) {
          final isDarkMode = state.isDarkMode;
          final backgroundColor = isDarkMode ? Colors.black : Colors.white;
          final textColor = isDarkMode ? Colors.white : Colors.black87;
          final mutedTextColor = isDarkMode ? Colors.white70 : Colors.black54;

          return Scaffold(
            backgroundColor: backgroundColor,
            appBar: AppBar(
              title: const Text('Reader'),
              backgroundColor: backgroundColor,
              foregroundColor: textColor,
              actions: [
                Tooltip(
                  message:
                      'Switch to ${state.readingMode == ReadingMode.teleprompter ? 'Focus' : 'Teleprompter'} Mode',
                  child: IconButton(
                    icon: Icon(
                      state.readingMode == ReadingMode.teleprompter
                          ? Icons.motion_photos_on
                          : Icons.article,
                    ),
                    onPressed: () {
                      final newMode =
                          state.readingMode == ReadingMode.teleprompter
                          ? ReadingMode.focus
                          : ReadingMode.teleprompter;
                      _bloc.add(ToggleReadingModeEvent(newMode));
                    },
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.tune),
                  onPressed: () => _showVisualSettingsSheet(context, state),
                ),
              ],
            ),
            body: state.readingMode == ReadingMode.focus && state.isPlaying
                ? FocusReaderView(state: state, isDarkMode: isDarkMode)
                : BlocListener<ReadingEngineBloc, ReadingEngineState>(
                    listener: (context, state) {
                      _ensureParagraphVisible(state.currentParagraphIndex);
                    },
                    child: ListView.builder(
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
                          return Container(
                            key: _paraKeys[index],
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Text(
                              paragraph,
                              style: TextStyle(
                                color: mutedTextColor,
                                fontSize: state.fontSize,
                                height: state.lineSpacing,
                              ),
                            ),
                          );
                        }

                        final words = paragraph.split(RegExp(r"\s+"));
                        final paraStart = start;
                        final activeWordInPara =
                            state.currentWordIndex - paraStart;

                        final spans = <TextSpan>[];
                        for (var i = 0; i < words.length; i++) {
                          final isActive = i == activeWordInPara;
                          spans.add(
                            TextSpan(
                              text: words[i],
                              style: TextStyle(
                                backgroundColor: isActive
                                    ? Colors.amberAccent
                                    : Colors.transparent,
                                color: isActive
                                    ? (isDarkMode ? Colors.black : Colors.black)
                                    : textColor,
                                fontWeight: isActive
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                fontSize: state.fontSize,
                                height: state.lineSpacing,
                              ),
                            ),
                          );
                          if (i != words.length - 1) {
                            spans.add(
                              TextSpan(
                                text: ' ',
                                style: TextStyle(
                                  color: textColor,
                                  fontSize: state.fontSize,
                                  height: state.lineSpacing,
                                ),
                              ),
                            );
                          }
                        }

                        return Container(
                          key: _paraKeys[index],
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: RichText(
                            text: TextSpan(
                              style: TextStyle(
                                color: textColor,
                                fontSize: state.fontSize,
                                height: state.lineSpacing,
                              ),
                              children: spans,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
            bottomNavigationBar: _buildControls(textColor, backgroundColor),
          );
        },
      ),
    );
  }

  void _showVisualSettingsSheet(
    BuildContext context,
    ReadingEngineState state,
  ) {
    var localWpm = state.wpm.toDouble();
    var localFontSize = state.fontSize;
    var localLineSpacing = state.lineSpacing;
    var localDarkMode = state.isDarkMode;

    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setLocalState) {
            final onSurfaceColor = localDarkMode
                ? Colors.white
                : Colors.black87;
            final sheetColor = localDarkMode ? Colors.black : Colors.white;

            return Container(
              color: sheetColor,
              padding: const EdgeInsets.all(16),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Reading Settings',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: onSurfaceColor,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'WPM: ${localWpm.toInt()}',
                      style: TextStyle(color: onSurfaceColor),
                    ),
                    Slider(
                      min: 150,
                      max: 1000,
                      value: localWpm,
                      onChanged: (v) {
                        setLocalState(() {
                          localWpm = v;
                        });
                        _bloc.add(SetWpmEvent(v.toInt()));
                      },
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Font Size: ${localFontSize.toStringAsFixed(1)}',
                      style: TextStyle(color: onSurfaceColor),
                    ),
                    Slider(
                      min: 12,
                      max: 48,
                      value: localFontSize,
                      onChanged: (v) {
                        setLocalState(() {
                          localFontSize = v;
                        });
                        _bloc.add(
                          UpdateVisualSettingsEvent(
                            fontSize: v,
                            lineSpacing: localLineSpacing,
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Line Spacing: ${localLineSpacing.toStringAsFixed(2)}',
                      style: TextStyle(color: onSurfaceColor),
                    ),
                    Slider(
                      min: 1,
                      max: 3,
                      value: localLineSpacing,
                      onChanged: (v) {
                        setLocalState(() {
                          localLineSpacing = v;
                        });
                        _bloc.add(
                          UpdateVisualSettingsEvent(
                            fontSize: localFontSize,
                            lineSpacing: v,
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'AMOLED Dark Mode',
                            style: TextStyle(color: onSurfaceColor),
                          ),
                        ),
                        Switch(
                          value: localDarkMode,
                          onChanged: (v) {
                            setLocalState(() {
                              localDarkMode = v;
                            });
                            _bloc.add(ToggleThemeEvent(v));
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildControls(Color textColor, Color backgroundColor) {
    return BlocBuilder<ReadingEngineBloc, ReadingEngineState>(
      builder: (context, state) {
        return SafeArea(
          child: Container(
            color: backgroundColor,
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                IconButton(
                  color: textColor,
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
                Text('${state.wpm} WPM', style: TextStyle(color: textColor)),
              ],
            ),
          ),
        );
      },
    );
  }
}
