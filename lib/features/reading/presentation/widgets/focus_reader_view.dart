import 'package:flutter/material.dart';
import '../../bloc/reading_engine_bloc.dart';

class FocusReaderView extends StatelessWidget {
  final ReadingEngineState state;
  final bool isDarkMode;

  const FocusReaderView({
    super.key,
    required this.state,
    required this.isDarkMode,
  });

  /// Calculate the Optimal Recognition Point (ORP) index for a word core.
  static int calculateOrpIndex(String word) {
    final length = word.length;
    if (length <= 1) return 0;
    if (length <= 5) return 1;
    if (length <= 9) return 2;
    if (length <= 13) return 3;
    return 4;
  }

  @override
  Widget build(BuildContext context) {
    final backgroundColor = isDarkMode ? Colors.black : Colors.white;
    final textColor = isDarkMode ? Colors.white : Colors.black87;

    if (state.currentWordIndex >= state.words.length) {
      return _buildEmptyState(backgroundColor, textColor);
    }

    final word = state.words[state.currentWordIndex];
    final wordMatch = RegExp(
      r'^(\W*)(.*?)(\W*)$',
      unicode: true,
    ).firstMatch(word);

    final leadingPunctuation = wordMatch?.group(1) ?? '';
    final coreWord = wordMatch?.group(2) ?? word;
    final trailingPunctuation = wordMatch?.group(3) ?? '';
    
    final orpIndex = calculateOrpIndex(coreWord.isEmpty ? word : coreWord);

    return Container(
      color: backgroundColor,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Top Guide Tick
              Container(
                width: 3,
                height: 14,
                decoration: BoxDecoration(
                  color: Colors.redAccent.withValues(alpha: 0.8),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),

              // Visual Frame with horizontal divider lines containing centered continuous word
              Container(
                padding: const EdgeInsets.symmetric(vertical: 28),
                width: double.infinity,
                decoration: BoxDecoration(
                  border: Border.symmetric(
                    horizontal: BorderSide(
                      color: isDarkMode
                          ? Colors.white.withValues(alpha: 0.12)
                          : Colors.black.withValues(alpha: 0.08),
                      width: 1.5,
                    ),
                  ),
                ),
                child: Center(
                  child: RichText(
                    textAlign: TextAlign.center,
                    text: TextSpan(
                      style: TextStyle(
                        fontSize: state.fontSize + 12,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                      children: _buildHighlightedWord(
                        leadingPunctuation: leadingPunctuation,
                        coreWord: coreWord,
                        trailingPunctuation: trailingPunctuation,
                        orpIndex: orpIndex,
                        textColor: textColor,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Bottom Guide Tick
              Container(
                width: 3,
                height: 14,
                decoration: BoxDecoration(
                  color: Colors.redAccent.withValues(alpha: 0.8),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Build the word with ORP character highlighted in red
  List<TextSpan> _buildHighlightedWord({
    required String leadingPunctuation,
    required String coreWord,
    required String trailingPunctuation,
    required int orpIndex,
    required Color textColor,
  }) {
    final spans = <TextSpan>[];

    for (var i = 0; i < leadingPunctuation.length; i++) {
      spans.add(
        TextSpan(
          text: leadingPunctuation[i],
          style: TextStyle(color: textColor.withValues(alpha: 0.8)),
        ),
      );
    }

    for (var i = 0; i < coreWord.length; i++) {
      if (i == orpIndex) {
        spans.add(
          TextSpan(
            text: coreWord[i],
            style: TextStyle(
              color: Colors.redAccent,
              fontWeight: FontWeight.w900,
              shadows: [
                Shadow(
                  color: Colors.redAccent.withValues(alpha: 0.4),
                  blurRadius: 8,
                ),
              ],
            ),
          ),
        );
      } else {
        spans.add(
          TextSpan(
            text: coreWord[i],
          ),
        );
      }
    }

    for (var i = 0; i < trailingPunctuation.length; i++) {
      spans.add(
        TextSpan(
          text: trailingPunctuation[i],
          style: TextStyle(color: textColor.withValues(alpha: 0.8)),
        ),
      );
    }

    return spans;
  }

  Widget _buildEmptyState(Color backgroundColor, Color textColor) {
    return Container(
      color: backgroundColor,
      child: Center(
        child: Text(
          'No text loaded',
          style: TextStyle(color: textColor, fontSize: 18),
        ),
      ),
    );
  }
}
