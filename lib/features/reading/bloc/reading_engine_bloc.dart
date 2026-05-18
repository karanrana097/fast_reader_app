import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/scheduler.dart';

part 'reading_engine_event.dart';
part 'reading_engine_state.dart';

class ReadingEngineBloc extends Bloc<ReadingEngineEvent, ReadingEngineState> {
  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;
  Duration _accumulated = Duration.zero;
  bool _tickerActive = false;

  ReadingEngineBloc({Ticker? ticker}) : super(ReadingEngineState.initial()) {
    _ticker = ticker ?? Ticker(_handleTick);
    _ticker.muted = true;
    _tickerActive = false;

    on<LoadDocumentEvent>(_onLoadDocument);
    on<PlayEvent>(_onPlay);
    on<PauseEvent>(_onPause);
    on<SetWpmEvent>(_onSetWpm);
    on<UpdateVisualSettingsEvent>(_onUpdateVisualSettings);
    on<ToggleThemeEvent>(_onToggleTheme);
    on<ToggleReadingModeEvent>(_onToggleReadingMode);
    on<ResetEvent>(_onReset);
    on<JumpToEvent>(_onJumpTo);
  }

  void _onLoadDocument(
    LoadDocumentEvent event,
    Emitter<ReadingEngineState> emit,
  ) {
    final paragraphs = event.paragraphs;
    final words = <String>[];
    final paragraphStartIndices = <int>[];
    var idx = 0;
    for (final p in paragraphs) {
      paragraphStartIndices.add(idx);
      final ws = p.split(RegExp(r"\s+"));
      words.addAll(ws);
      idx += ws.length;
    }
    emit(
      state.copyWith(
        paragraphs: paragraphs,
        words: words,
        paragraphStartIndices: paragraphStartIndices,
        totalWords: words.length,
        currentWordIndex: 0,
      ),
    );
  }

  void _onPlay(PlayEvent event, Emitter<ReadingEngineState> emit) {
    if (state.totalWords == 0) {
      return;
    }
    if (_tickerActive) {
      return;
    }

    _lastTick = Duration.zero;
    _accumulated = Duration.zero;
    _ticker.muted = false;
    _ticker.start();
    _tickerActive = true;

    emit(state.copyWith(isPlaying: true));
  }

  void _handleTick(Duration elapsed) {
    final delta = elapsed - _lastTick;
    _lastTick = elapsed;
    _accumulated += delta;
    final delayMs = _computeDelayForCurrentWord();
    if (_accumulated.inMilliseconds >= delayMs) {
      _accumulated = Duration.zero;
      final next = (state.currentWordIndex + 1).clamp(0, state.totalWords - 1);
      add(JumpToEvent(next));
    }
  }

  void _onPause(PauseEvent event, Emitter<ReadingEngineState> emit) {
    if (!_tickerActive) {
      return;
    }
    _ticker.muted = true;
    _ticker.stop();
    _tickerActive = false;
    emit(state.copyWith(isPlaying: false));
  }

  void _onSetWpm(SetWpmEvent event, Emitter<ReadingEngineState> emit) {
    emit(state.copyWith(wpm: event.wpm));
  }

  void _onUpdateVisualSettings(
    UpdateVisualSettingsEvent event,
    Emitter<ReadingEngineState> emit,
  ) {
    emit(
      state.copyWith(fontSize: event.fontSize, lineSpacing: event.lineSpacing),
    );
  }

  void _onToggleTheme(
    ToggleThemeEvent event,
    Emitter<ReadingEngineState> emit,
  ) {
    emit(state.copyWith(isDarkMode: event.isDarkMode));
  }

  void _onToggleReadingMode(
    ToggleReadingModeEvent event,
    Emitter<ReadingEngineState> emit,
  ) {
    emit(state.copyWith(readingMode: event.mode));
  }

  void _onReset(ResetEvent event, Emitter<ReadingEngineState> emit) {
    _ticker.muted = true;
    _ticker.stop();
    _tickerActive = false;
    emit(state.copyWith(isPlaying: false, currentWordIndex: 0));
  }

  void _onJumpTo(JumpToEvent event, Emitter<ReadingEngineState> emit) {
    final idx = event.index.clamp(0, state.totalWords - 1);
    // find paragraph index
    var para = 0;
    for (var i = 0; i < state.paragraphStartIndices.length; i++) {
      final start = state.paragraphStartIndices[i];
      final nextStart = (i + 1 < state.paragraphStartIndices.length)
          ? state.paragraphStartIndices[i + 1]
          : state.totalWords;
      if (idx >= start && idx < nextStart) {
        para = i;
        break;
      }
    }
    emit(state.copyWith(currentWordIndex: idx, currentParagraphIndex: para));
  }

  int _computeDelayForCurrentWord() {
    final baseDelay = (60.0 / state.wpm) * 1000.0;
    if (state.currentWordIndex < 0 ||
        state.currentWordIndex >= state.words.length) {
      return baseDelay.toInt();
    }
    final word = state.words[state.currentWordIndex];

    // Apply word weighting based on length for more natural reading
    double multiplier = 1.0;
    if (state.readingMode == ReadingMode.focus) {
      if (word.length > 8) {
        multiplier = 1.2; // Long words need more time
      } else if (word.length < 3) {
        multiplier = 0.8; // Short words are faster
      }
    }

    // Apply punctuation delay
    if (word.endsWith('.') ||
        word.endsWith(',') ||
        word.endsWith('?') ||
        word.endsWith('!')) {
      return (baseDelay * 1.8 * multiplier).toInt();
    }
    return (baseDelay * multiplier).toInt();
  }

  @override
  Future<void> close() {
    _ticker.stop();
    _ticker.dispose();
    return super.close();
  }
}
