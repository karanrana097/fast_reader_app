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

  /// Calculate the Optimal Recognition Point (ORP) index for a word
  static int _calculateORP(String word) {
    final length = word.length;
    if (length <= 1) return 0;
    if (length <= 5) return 1;
    if (length <= 9) return 2;
    if (length <= 13) return 3;
    return 4;
  }

  @override
  Widget build(BuildContext context) {
    if (state.currentWordIndex >= state.words.length) {
      return _buildEmptyState();
    }

    final word = state.words[state.currentWordIndex];
    final orpIndex = _calculateORP(word);
    final textColor = isDarkMode ? Colors.white : Colors.black87;
    final backgroundColor = isDarkMode ? Colors.black : Colors.white;

    return Container(
      color: backgroundColor,
      child: ShaderMask(
        shaderCallback: (bounds) {
          return LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.transparent,
              Colors.black,
              Colors.black,
              Colors.transparent,
            ],
            stops: const [0.0, 0.15, 0.85, 1.0],
          ).createShader(bounds);
        },
        blendMode: BlendMode.dstIn,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Top guide tick
            Container(width: 2, height: 12, color: Colors.grey[600]),
            const SizedBox(height: 12),
            // Word display with ORP highlighting
            Center(
              child: RichText(
                text: TextSpan(
                  children: _buildHighlightedWord(word, orpIndex, textColor),
                  style: TextStyle(
                    fontSize: state.fontSize + 8,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Bottom guide tick
            Container(width: 2, height: 12, color: Colors.grey[600]),
          ],
        ),
      ),
    );
  }

  /// Build the word with ORP character highlighted in red
  List<TextSpan> _buildHighlightedWord(
    String word,
    int orpIndex,
    Color textColor,
  ) {
    final spans = <TextSpan>[];

    for (int i = 0; i < word.length; i++) {
      if (i == orpIndex) {
        spans.add(
          TextSpan(
            text: word[i],
            style: TextStyle(
              color: Colors.red,
              fontWeight: FontWeight.bold,
              fontSize: state.fontSize + 10,
            ),
          ),
        );
      } else {
        spans.add(
          TextSpan(
            text: word[i],
            style: TextStyle(color: textColor, fontSize: state.fontSize + 8),
          ),
        );
      }
    }

    return spans;
  }

  Widget _buildEmptyState() {
    final textColor = isDarkMode ? Colors.white : Colors.black87;
    final backgroundColor = isDarkMode ? Colors.black : Colors.white;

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
