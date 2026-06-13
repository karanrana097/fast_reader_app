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

    // Split the word into Left side, ORP center character, and Right side.
    // This allows alignment of the ORP character strictly at the horizontal center,
    // which prevents the user's eyes from scanning left-to-right as words change size.
    final leftText = leadingPunctuation + (coreWord.isNotEmpty ? coreWord.substring(0, orpIndex) : '');
    final orpChar = coreWord.isNotEmpty ? coreWord[orpIndex] : '';
    final rightText = (coreWord.isNotEmpty ? coreWord.substring(orpIndex + 1) : '') + trailingPunctuation;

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

              // Visual Frame with horizontal divider lines
              Container(
                padding: const EdgeInsets.symmetric(vertical: 24),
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
                child: Row(
                  children: [
                    // Left Side: Right-Aligned
                    Expanded(
                      child: Text(
                        leftText,
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontSize: state.fontSize + 12,
                          fontWeight: FontWeight.w700,
                          color: textColor.withValues(alpha: 0.9),
                        ),
                      ),
                    ),

                    // ORP Character: Fixed width & Centered
                    Container(
                      width: 36,
                      alignment: Alignment.center,
                      child: Text(
                        orpChar,
                        style: TextStyle(
                          fontSize: state.fontSize + 16,
                          fontWeight: FontWeight.w900,
                          color: Colors.redAccent,
                          shadows: [
                            Shadow(
                              color: Colors.redAccent.withValues(alpha: 0.4),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Right Side: Left-Aligned
                    Expanded(
                      child: Text(
                        rightText,
                        textAlign: TextAlign.left,
                        style: TextStyle(
                          fontSize: state.fontSize + 12,
                          fontWeight: FontWeight.w700,
                          color: textColor.withValues(alpha: 0.9),
                        ),
                      ),
                    ),
                  ],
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
