part of 'reading_engine_bloc.dart';

class ReadingEngineState extends Equatable {
  final List<String> paragraphs;
  final List<String> words;
  final List<int> paragraphStartIndices;
  final int totalWords;
  final int currentWordIndex;
  final int currentParagraphIndex;
  final bool isPlaying;
  final int wpm;
  final double fontSize;
  final double lineSpacing;
  final bool isDarkMode;

  const ReadingEngineState({
    required this.paragraphs,
    required this.words,
    required this.paragraphStartIndices,
    required this.totalWords,
    required this.currentWordIndex,
    required this.currentParagraphIndex,
    required this.isPlaying,
    required this.wpm,
    required this.fontSize,
    required this.lineSpacing,
    required this.isDarkMode,
  });

  factory ReadingEngineState.initial() => ReadingEngineState(
    paragraphs: const [],
    words: const [],
    paragraphStartIndices: const [],
    totalWords: 0,
    currentWordIndex: 0,
    currentParagraphIndex: 0,
    isPlaying: false,
    wpm: 300,
    fontSize: 20,
    lineSpacing: 1.5,
    isDarkMode: false,
  );

  ReadingEngineState copyWith({
    List<String>? paragraphs,
    List<String>? words,
    List<int>? paragraphStartIndices,
    int? totalWords,
    int? currentWordIndex,
    int? currentParagraphIndex,
    bool? isPlaying,
    int? wpm,
    double? fontSize,
    double? lineSpacing,
    bool? isDarkMode,
  }) {
    return ReadingEngineState(
      paragraphs: paragraphs ?? this.paragraphs,
      words: words ?? this.words,
      paragraphStartIndices:
          paragraphStartIndices ?? this.paragraphStartIndices,
      totalWords: totalWords ?? this.totalWords,
      currentWordIndex: currentWordIndex ?? this.currentWordIndex,
      currentParagraphIndex:
          currentParagraphIndex ?? this.currentParagraphIndex,
      isPlaying: isPlaying ?? this.isPlaying,
      wpm: wpm ?? this.wpm,
      fontSize: fontSize ?? this.fontSize,
      lineSpacing: lineSpacing ?? this.lineSpacing,
      isDarkMode: isDarkMode ?? this.isDarkMode,
    );
  }

  @override
  List<Object?> get props => [
    paragraphs,
    words,
    paragraphStartIndices,
    totalWords,
    currentWordIndex,
    currentParagraphIndex,
    isPlaying,
    wpm,
    fontSize,
    lineSpacing,
    isDarkMode,
  ];
}
