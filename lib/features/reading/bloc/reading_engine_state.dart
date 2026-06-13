part of 'reading_engine_bloc.dart';

enum ReadingMode { teleprompter, focus }
enum AccelerationTrigger {
  everySecond,
  every5Seconds,
  every10Seconds,
  every30Seconds,
  everyParagraph,
}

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
  final ReadingMode readingMode;
  final String? documentId;
  final bool isAutoAccelerationEnabled;
  final int accelerationStep;
  final AccelerationTrigger accelerationTrigger;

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
    required this.readingMode,
    this.documentId,
    required this.isAutoAccelerationEnabled,
    required this.accelerationStep,
    required this.accelerationTrigger,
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
    readingMode: ReadingMode.focus,
    documentId: null,
    isAutoAccelerationEnabled: false,
    accelerationStep: 10,
    accelerationTrigger: AccelerationTrigger.every30Seconds,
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
    ReadingMode? readingMode,
    String? documentId,
    bool? isAutoAccelerationEnabled,
    int? accelerationStep,
    AccelerationTrigger? accelerationTrigger,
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
      readingMode: readingMode ?? this.readingMode,
      documentId: documentId ?? this.documentId,
      isAutoAccelerationEnabled:
          isAutoAccelerationEnabled ?? this.isAutoAccelerationEnabled,
      accelerationStep: accelerationStep ?? this.accelerationStep,
      accelerationTrigger: accelerationTrigger ?? this.accelerationTrigger,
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
    readingMode,
    documentId,
    isAutoAccelerationEnabled,
    accelerationStep,
    accelerationTrigger,
  ];
}
