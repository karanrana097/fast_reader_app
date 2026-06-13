import 'dart:async';
import 'dart:math' as math;

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/scheduler.dart';
import '../../ingestion/data/local_storage/local_storage_service.dart';

part 'reading_engine_event.dart';
part 'reading_engine_state.dart';

class ReadingEngineBloc extends Bloc<ReadingEngineEvent, ReadingEngineState> {
  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;
  Duration _accumulated = Duration.zero;
  bool _tickerActive = false;

  // Track auto-acceleration progress
  Duration _timeAccumulatedForAcceleration = Duration.zero;
  int _paragraphsReadSinceLastAcceleration = 0;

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
    on<UpdateAccelerationSettingsEvent>(_onUpdateAccelerationSettings);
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
      final ws = p
          .split(RegExp(r"\s+"))
          .where((word) => word.isNotEmpty)
          .toList();
      words.addAll(ws);
      idx += ws.length;
    }

    final totalWords = words.length;
    final startWordIdx = event.initialWordIndex.clamp(0, totalWords > 0 ? totalWords - 1 : 0);

    var startParaIdx = 0;
    for (var i = 0; i < paragraphStartIndices.length; i++) {
      final start = paragraphStartIndices[i];
      final nextStart = (i + 1 < paragraphStartIndices.length)
          ? paragraphStartIndices[i + 1]
          : totalWords;
      if (startWordIdx >= start && startWordIdx < nextStart) {
        startParaIdx = i;
        break;
      }
    }

    emit(
      state.copyWith(
        paragraphs: paragraphs,
        words: words,
        paragraphStartIndices: paragraphStartIndices,
        totalWords: totalWords,
        currentWordIndex: startWordIdx,
        currentParagraphIndex: startParaIdx,
        documentId: event.documentId,
      ),
    );
    _timeAccumulatedForAcceleration = Duration.zero;
    _paragraphsReadSinceLastAcceleration = 0;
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
    _timeAccumulatedForAcceleration = Duration.zero;
    _paragraphsReadSinceLastAcceleration = 0;

    _ticker.muted = false;
    _ticker.start();
    _tickerActive = true;

    emit(state.copyWith(isPlaying: true));
  }

  void _handleTick(Duration elapsed) {
    final delta = elapsed - _lastTick;
    _lastTick = elapsed;
    _accumulated += delta;

    if (state.isAutoAccelerationEnabled &&
        state.accelerationTrigger != AccelerationTrigger.everyParagraph) {
      _timeAccumulatedForAcceleration += delta;
      
      int intervalSeconds = 30;
      switch (state.accelerationTrigger) {
        case AccelerationTrigger.everySecond:
          intervalSeconds = 1;
          break;
        case AccelerationTrigger.every5Seconds:
          intervalSeconds = 5;
          break;
        case AccelerationTrigger.every10Seconds:
          intervalSeconds = 10;
          break;
        case AccelerationTrigger.every30Seconds:
          intervalSeconds = 30;
          break;
        default:
          break;
      }
      
      final intervalMs = intervalSeconds * 1000;
      if (_timeAccumulatedForAcceleration.inMilliseconds >= intervalMs) {
        _timeAccumulatedForAcceleration = Duration.zero;
        final newWpm = (state.wpm + state.accelerationStep).clamp(150, 1000);
        add(SetWpmEvent(newWpm));
      }
    }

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

    _timeAccumulatedForAcceleration = Duration.zero;
    _paragraphsReadSinceLastAcceleration = 0;

    emit(state.copyWith(isPlaying: false));
    if (state.documentId != null) {
      LocalStorageService().saveProgress(state.documentId!, state.currentWordIndex);
    }
  }

  void _onSetWpm(SetWpmEvent event, Emitter<ReadingEngineState> emit) {
    _timeAccumulatedForAcceleration = Duration.zero;
    _paragraphsReadSinceLastAcceleration = 0;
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
    _timeAccumulatedForAcceleration = Duration.zero;
    _paragraphsReadSinceLastAcceleration = 0;
    emit(state.copyWith(isPlaying: false, currentWordIndex: 0, currentParagraphIndex: 0));
    if (state.documentId != null) {
      LocalStorageService().saveProgress(state.documentId!, 0);
    }
  }

  void _onJumpTo(JumpToEvent event, Emitter<ReadingEngineState> emit) {
    final idx = event.index.clamp(0, state.totalWords - 1);
    final isSequential = idx == state.currentWordIndex + 1;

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

    int targetWpm = state.wpm;

    if (state.isAutoAccelerationEnabled && isSequential) {
      if (state.accelerationTrigger == AccelerationTrigger.everyParagraph) {
        if (para == state.currentParagraphIndex + 1) {
          _paragraphsReadSinceLastAcceleration++;
          if (_paragraphsReadSinceLastAcceleration >= 1) {
            _paragraphsReadSinceLastAcceleration = 0;
            targetWpm = (state.wpm + state.accelerationStep).clamp(150, 1000);
          }
        }
      }
    } else if (!isSequential) {
      _timeAccumulatedForAcceleration = Duration.zero;
      _paragraphsReadSinceLastAcceleration = 0;
    }

    emit(state.copyWith(
      currentWordIndex: idx,
      currentParagraphIndex: para,
      wpm: targetWpm,
    ));

    if (state.documentId != null) {
      final isNearEnd = idx == state.totalWords - 1;
      final isManualJump = !_tickerActive;
      final isPeriodicSave = idx % 10 == 0;
      if (isManualJump || isPeriodicSave || isNearEnd) {
        LocalStorageService().saveProgress(state.documentId!, idx);
      }
    }
  }

  void _onUpdateAccelerationSettings(
    UpdateAccelerationSettingsEvent event,
    Emitter<ReadingEngineState> emit,
  ) {
    emit(state.copyWith(
      isAutoAccelerationEnabled: event.isAutoAccelerationEnabled ?? state.isAutoAccelerationEnabled,
      accelerationStep: event.accelerationStep ?? state.accelerationStep,
      accelerationTrigger: event.accelerationTrigger ?? state.accelerationTrigger,
    ));
  }

  int _computeDelayForCurrentWord() {
    if (state.currentWordIndex < 0 ||
        state.currentWordIndex >= state.words.length) {
      return computeNaturalDelayMs(
        word: '',
        wpm: state.wpm,
        mode: state.readingMode,
      );
    }
    return computeNaturalDelayMs(
      word: state.words[state.currentWordIndex],
      wpm: state.wpm,
      mode: state.readingMode,
    );
  }

  static int computeNaturalDelayMs({
    required String word,
    required int wpm,
    required ReadingMode mode,
  }) {
    final safeWpm = math.max(1, wpm);
    final baseDelayMs = 60000 / safeWpm;
    final trimmedWord = word.trim();
    if (trimmedWord.isEmpty) {
      return baseDelayMs.round();
    }

    final coreWord = trimmedWord.replaceAll(
      RegExp(r'^[^\p{L}\p{N}]+|[^\p{L}\p{N}]+$', unicode: true),
      '',
    );
    final referenceWord = coreWord.isEmpty ? trimmedWord : coreWord;
    final wordLength = referenceWord.length;

    double lengthMultiplier = 1.0;
    if (wordLength <= 2) {
      lengthMultiplier = 0.82;
    } else if (wordLength >= 10) {
      lengthMultiplier = 1.18;
    } else if (wordLength >= 7) {
      lengthMultiplier = 1.08;
    }

    double punctuationMultiplier = 1.0;
    final sentenceEnd =
        trimmedWord.endsWith('.') ||
        trimmedWord.endsWith('!') ||
        trimmedWord.endsWith('?');
    final clauseBreak =
        trimmedWord.endsWith(',') ||
        trimmedWord.endsWith(';') ||
        trimmedWord.endsWith(':');
    if (sentenceEnd) {
      punctuationMultiplier = 1.8;
    } else if (clauseBreak) {
      punctuationMultiplier = 1.28;
    }

    final modeMultiplier = mode == ReadingMode.focus ? 1.04 : 1.0;
    final delayMs =
        baseDelayMs * lengthMultiplier * punctuationMultiplier * modeMultiplier;
    return math.max(35, delayMs.round());
  }

  @override
  Future<void> close() {
    _ticker.stop();
    _ticker.dispose();
    return super.close();
  }
}
