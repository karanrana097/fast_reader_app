part of 'reading_engine_bloc.dart';

abstract class ReadingEngineEvent {}

class LoadDocumentEvent extends ReadingEngineEvent {
  final List<String> paragraphs;
  final int initialWordIndex;
  final String? documentId;

  LoadDocumentEvent(
    this.paragraphs, {
    this.initialWordIndex = 0,
    this.documentId,
  });
}

class PlayEvent extends ReadingEngineEvent {}

class PauseEvent extends ReadingEngineEvent {}

class SetWpmEvent extends ReadingEngineEvent {
  final int wpm;
  SetWpmEvent(this.wpm);
}

class UpdateVisualSettingsEvent extends ReadingEngineEvent {
  final double fontSize;
  final double lineSpacing;

  UpdateVisualSettingsEvent({
    required this.fontSize,
    required this.lineSpacing,
  });
}

class ToggleThemeEvent extends ReadingEngineEvent {
  final bool isDarkMode;
  ToggleThemeEvent(this.isDarkMode);
}

class ToggleReadingModeEvent extends ReadingEngineEvent {
  final ReadingMode mode;
  ToggleReadingModeEvent(this.mode);
}

class ResetEvent extends ReadingEngineEvent {}

class JumpToEvent extends ReadingEngineEvent {
  final int index;
  JumpToEvent(this.index);
}
