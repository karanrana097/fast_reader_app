import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/reading_engine_bloc.dart';
import 'widgets/focus_reader_view.dart';
import '../../ingestion/data/local_storage/local_storage_service.dart';

class ReadingPage extends StatefulWidget {
  final List<String> paragraphs;
  final String? documentId;

  const ReadingPage({
    super.key,
    required this.paragraphs,
    this.documentId,
  });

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

    // Fetch previous progress if documentId exists
    int initialWordIdx = 0;
    if (widget.documentId != null) {
      initialWordIdx = LocalStorageService().getProgress(widget.documentId!);
    }

    _bloc.add(LoadDocumentEvent(
      widget.paragraphs,
      initialWordIndex: initialWordIdx,
      documentId: widget.documentId,
    ));

    _paraKeys.addAll(
      List.generate(widget.paragraphs.length, (_) => GlobalKey()),
    );
  }

  @override
  void dispose() {
    // Save final progress to Hive on page close/dispose
    if (widget.documentId != null) {
      LocalStorageService().saveProgress(
        widget.documentId!,
        _bloc.state.currentWordIndex,
      );
    }
    _bloc.close();
    _scrollController.dispose();
    super.dispose();
  }

  void _ensureParagraphVisible(int paraIndex) {
    if (paraIndex < 0 || paraIndex >= _paraKeys.length) return;
    final key = _paraKeys[paraIndex];
    final ctx = key.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      duration: const Duration(milliseconds: 300),
      alignment: 0.5,
    );
  }

  String _formatRemainingTime(int currentIdx, int totalWords, int wpm) {
    if (wpm <= 0 || totalWords <= 0) return '0s left';
    final wordsLeft = totalWords - currentIdx;
    final double totalSeconds = (wordsLeft * 60) / wpm;
    final minutes = totalSeconds ~/ 60;
    final seconds = (totalSeconds % 60).round();

    if (minutes > 0) {
      return '${minutes}m ${seconds}s left';
    } else {
      return '${seconds}s left';
    }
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
              title: const Text('Reader Studio'),
              backgroundColor: backgroundColor,
              foregroundColor: textColor,
              elevation: 0,
              actions: [
                Tooltip(
                  message: 'Switch Reading Mode',
                  child: IconButton(
                    icon: Icon(
                      state.readingMode == ReadingMode.teleprompter
                          ? Icons.center_focus_strong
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
                      padding: const EdgeInsets.only(
                        left: 18,
                        right: 18,
                        top: 16,
                        bottom: 80,
                      ),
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
                                    ? Colors.black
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
            bottomNavigationBar: _buildControls(state, textColor, backgroundColor),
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
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setLocalState) {
            final onSurfaceColor = localDarkMode ? Colors.white : Colors.black87;
            final sheetColor = localDarkMode ? Colors.grey.shade900 : Colors.white;

            return Container(
              decoration: BoxDecoration(
                color: sheetColor,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              ),
              padding: const EdgeInsets.all(20),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Visual Customization',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: onSurfaceColor,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Reading Speed: ${localWpm.toInt()} WPM',
                      style: TextStyle(color: onSurfaceColor, fontWeight: FontWeight.w500),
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
                    const SizedBox(height: 12),
                    Text(
                      'Text Font Size: ${localFontSize.toStringAsFixed(1)} pt',
                      style: TextStyle(color: onSurfaceColor, fontWeight: FontWeight.w500),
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
                    const SizedBox(height: 12),
                    Text(
                      'Line Height Spacing: ${localLineSpacing.toStringAsFixed(2)}',
                      style: TextStyle(color: onSurfaceColor, fontWeight: FontWeight.w500),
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
                    const SizedBox(height: 12),
                    Divider(color: onSurfaceColor.withValues(alpha: 0.15)),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'AMOLED Dark Mode',
                            style: TextStyle(color: onSurfaceColor, fontWeight: FontWeight.w500),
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

  Widget _buildControls(ReadingEngineState state, Color textColor, Color backgroundColor) {
    final wordCount = state.totalWords;
    final currentIdx = state.currentWordIndex;
    
    final formattedTimeRemaining = _formatRemainingTime(currentIdx, wordCount, state.wpm);
    final progressText = 'Word ${currentIdx + 1} of $wordCount';

    return SafeArea(
      child: Container(
        color: backgroundColor,
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Row 1: Estimated remaining time & word count progress
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  formattedTimeRemaining,
                  style: TextStyle(color: textColor.withValues(alpha: 0.8), fontSize: 13, fontWeight: FontWeight.w600),
                ),
                Text(
                  progressText,
                  style: TextStyle(color: textColor.withValues(alpha: 0.8), fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ],
            ),
            const SizedBox(height: 4),

            // Row 2: Progress Slider (Scrubber)
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 4,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
              ),
              child: Slider(
                min: 0,
                max: wordCount > 0 ? (wordCount - 1).toDouble() : 0.0,
                value: currentIdx.toDouble(),
                onChanged: (val) {
                  _bloc.add(JumpToEvent(val.toInt()));
                },
              ),
            ),

            // Row 3: Action Buttons (Play/Pause, Reset, Speed indicator)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Reset button
                IconButton(
                  color: textColor.withValues(alpha: 0.7),
                  icon: const Icon(Icons.replay),
                  tooltip: 'Restart from beginning',
                  onPressed: () => _bloc.add(ResetEvent()),
                ),

                // Play / Pause in center
                Ink(
                  decoration: ShapeDecoration(
                    color: textColor.withValues(alpha: 0.08),
                    shape: const CircleBorder(),
                  ),
                  child: IconButton(
                    color: textColor,
                    iconSize: 32,
                    icon: Icon(state.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded),
                    onPressed: () {
                      if (state.isPlaying) {
                        _bloc.add(PauseEvent());
                      } else {
                        _bloc.add(PlayEvent());
                      }
                    },
                  ),
                ),

                // Speed label indicator
                Text(
                  '${state.wpm} WPM',
                  style: TextStyle(color: textColor, fontSize: 14, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
