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
    // Retrieve the global ReadingEngineBloc from parent context
    _bloc = BlocProvider.of<ReadingEngineBloc>(context);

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
    // Pause the reading ticker so it stops running in the background
    _bloc.add(PauseEvent());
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
    return BlocBuilder<ReadingEngineBloc, ReadingEngineState>(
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
          body: state.readingMode == ReadingMode.focus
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
                      bottom: 180, // Extended bottom padding so text isn't covered by floating controls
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
    );
  }

  void _showVisualSettingsSheet(
    BuildContext context,
    ReadingEngineState initialState,
  ) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return BlocBuilder<ReadingEngineBloc, ReadingEngineState>(
          bloc: _bloc,
          builder: (context, state) {
            final onSurfaceColor = state.isDarkMode ? Colors.white : Colors.black87;
            final sheetColor = state.isDarkMode ? Colors.grey.shade900 : Colors.white;
            final theme = Theme.of(context);
            final mutedTextColor = state.isDarkMode ? Colors.white70 : Colors.black54;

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
                      'Reading Speed: ${state.wpm} WPM',
                      style: TextStyle(color: onSurfaceColor, fontWeight: FontWeight.w500),
                    ),
                    Slider(
                      min: 150,
                      max: 1000,
                      value: state.wpm.toDouble(),
                      onChanged: (v) {
                        _bloc.add(SetWpmEvent(v.toInt()));
                      },
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Text Font Size: ${state.fontSize.toStringAsFixed(1)} pt',
                      style: TextStyle(color: onSurfaceColor, fontWeight: FontWeight.w500),
                    ),
                    Slider(
                      min: 12,
                      max: 48,
                      value: state.fontSize,
                      onChanged: (v) {
                        _bloc.add(
                          UpdateVisualSettingsEvent(
                            fontSize: v,
                            lineSpacing: state.lineSpacing,
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Line Height Spacing: ${state.lineSpacing.toStringAsFixed(2)}',
                      style: TextStyle(color: onSurfaceColor, fontWeight: FontWeight.w500),
                    ),
                    Slider(
                      min: 1,
                      max: 3,
                      value: state.lineSpacing,
                      onChanged: (v) {
                        _bloc.add(
                          UpdateVisualSettingsEvent(
                            fontSize: state.fontSize,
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
                          value: state.isDarkMode,
                          onChanged: (v) {
                            _bloc.add(ToggleThemeEvent(v));
                          },
                        ),
                      ],
                    ),
                    Divider(color: onSurfaceColor.withValues(alpha: 0.15)),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Auto Speed Acceleration',
                                style: TextStyle(
                                  color: onSurfaceColor,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                'Gradually increase speed automatically',
                                style: TextStyle(color: mutedTextColor, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: state.isAutoAccelerationEnabled,
                          onChanged: (v) {
                            _bloc.add(UpdateAccelerationSettingsEvent(
                              isAutoAccelerationEnabled: v,
                            ));
                          },
                        ),
                      ],
                    ),
                    if (state.isAutoAccelerationEnabled) ...[
                      const SizedBox(height: 16),
                      Text(
                        'Increment Pace',
                        style: TextStyle(
                          color: onSurfaceColor,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [5, 10, 25, 50].map((step) {
                          final isSelected = state.accelerationStep == step;
                          return ChoiceChip(
                            label: Text('+$step WPM'),
                            selected: isSelected,
                            selectedColor: theme.colorScheme.primary.withValues(alpha: 0.2),
                            labelStyle: TextStyle(
                              color: isSelected ? theme.colorScheme.primary : onSurfaceColor,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            ),
                            onSelected: (selected) {
                              if (selected) {
                                _bloc.add(UpdateAccelerationSettingsEvent(
                                  accelerationStep: step,
                                ));
                              }
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Increase Speed Every',
                        style: TextStyle(
                          color: onSurfaceColor,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: AccelerationTrigger.values.map((trigger) {
                          final isSelected = state.accelerationTrigger == trigger;
                          String label = '';
                          switch (trigger) {
                            case AccelerationTrigger.everySecond:
                              label = '1 Second';
                              break;
                            case AccelerationTrigger.every5Seconds:
                              label = '5 Seconds';
                              break;
                            case AccelerationTrigger.every10Seconds:
                              label = '10 Seconds';
                              break;
                            case AccelerationTrigger.every30Seconds:
                              label = '30 Seconds';
                              break;
                            case AccelerationTrigger.everyParagraph:
                              label = 'Paragraph';
                              break;
                          }
                          return ChoiceChip(
                            label: Text(label),
                            selected: isSelected,
                            selectedColor: theme.colorScheme.primary.withValues(alpha: 0.2),
                            labelStyle: TextStyle(
                              color: isSelected ? theme.colorScheme.primary : onSurfaceColor,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            ),
                            onSelected: (selected) {
                              if (selected) {
                                _bloc.add(UpdateAccelerationSettingsEvent(
                                  accelerationTrigger: trigger,
                                ));
                              }
                            },
                          );
                        }).toList(),
                      ),
                    ],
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
    final theme = Theme.of(context);
    final wordCount = state.totalWords;
    final currentIdx = state.currentWordIndex;
    
    final formattedTimeRemaining = _formatRemainingTime(currentIdx, wordCount, state.wpm);
    final progressText = 'Word ${currentIdx + 1} of $wordCount';

    final barColor = state.isDarkMode ? const Color(0xFF1E293B) : Colors.white;
    final outlineColor = state.isDarkMode ? const Color(0xFF334155) : const Color(0xFFE5E7EB);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Card(
          elevation: 12,
          color: barColor,
          shadowColor: Colors.black.withValues(alpha: state.isDarkMode ? 0.4 : 0.1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(color: outlineColor, width: 1.5),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 14.0),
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
                      style: TextStyle(
                        color: textColor.withValues(alpha: 0.8),
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.1,
                      ),
                    ),
                    Text(
                      progressText,
                      style: TextStyle(
                        color: textColor.withValues(alpha: 0.8),
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.1,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),

                // Row 2: Progress Slider (Scrubber)
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 4,
                    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                    overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                    activeTrackColor: theme.colorScheme.primary,
                    inactiveTrackColor: theme.colorScheme.primary.withValues(alpha: 0.2),
                    thumbColor: theme.colorScheme.primary,
                    overlayColor: theme.colorScheme.primary.withValues(alpha: 0.12),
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
                      icon: const Icon(Icons.replay_rounded),
                      tooltip: 'Restart from beginning',
                      onPressed: () => _bloc.add(ResetEvent()),
                    ),

                    // Play / Pause in center
                    Container(
                      height: 52,
                      width: 52,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: theme.colorScheme.primary.withValues(alpha: 0.3),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          )
                        ],
                      ),
                      child: IconButton(
                        color: Colors.white,
                        iconSize: 28,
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
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: state.isAutoAccelerationEnabled
                            ? theme.colorScheme.primary.withValues(alpha: 0.12)
                            : theme.colorScheme.secondary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (state.isAutoAccelerationEnabled) ...[
                            Icon(
                              Icons.bolt_rounded,
                              size: 14,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: 4),
                          ],
                          Text(
                            '${state.wpm} WPM',
                            style: TextStyle(
                              color: state.isAutoAccelerationEnabled
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.secondary,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
