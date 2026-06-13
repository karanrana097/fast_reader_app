import 'package:flutter_test/flutter_test.dart';
import 'package:fast_reader_app/features/reading/bloc/reading_engine_bloc.dart';
import 'package:fast_reader_app/features/reading/presentation/widgets/focus_reader_view.dart';

void main() {
  group('Focus Mode (RSVP + ORP) Tests', () {
    late ReadingEngineBloc readingBloc;

    setUp(() {
      readingBloc = ReadingEngineBloc();
    });

    tearDown(() {
      readingBloc.close();
    });

    test('Initial state uses the 300 WPM visual-first default', () {
      expect(readingBloc.state.wpm, 300);
      expect(readingBloc.state.readingMode, ReadingMode.teleprompter);
    });

    test('Can toggle reading mode', () async {
      readingBloc.add(ToggleReadingModeEvent(ReadingMode.focus));
      await Future.delayed(const Duration(milliseconds: 100));
      expect(readingBloc.state.readingMode, ReadingMode.focus);

      readingBloc.add(ToggleReadingModeEvent(ReadingMode.teleprompter));
      await Future.delayed(const Duration(milliseconds: 100));
      expect(readingBloc.state.readingMode, ReadingMode.teleprompter);
    });

    test('Document loads correctly with paragraphs', () async {
      final paragraphs = [
        'This is the first paragraph.',
        'This is the second paragraph.',
      ];
      readingBloc.add(LoadDocumentEvent(paragraphs));
      await Future.delayed(const Duration(milliseconds: 100));

      expect(readingBloc.state.paragraphs, paragraphs);
      expect(readingBloc.state.words.isNotEmpty, true);
      expect(readingBloc.state.totalWords > 0, true);
    });

    test('Document loads with non-zero initial word index mapped to correct paragraph', () async {
      final paragraphs = [
        'First paragraph has five words.',
        'Second paragraph has another six words here.',
      ];
      readingBloc.add(LoadDocumentEvent(paragraphs, initialWordIndex: 6));
      await Future.delayed(const Duration(milliseconds: 100));

      expect(readingBloc.state.currentWordIndex, 6);
      expect(readingBloc.state.currentParagraphIndex, 1);
    });

    test('WPM setting works correctly', () async {
      readingBloc.add(LoadDocumentEvent(['Test paragraph.']));
      await Future.delayed(const Duration(milliseconds: 100));

      readingBloc.add(SetWpmEvent(500));
      await Future.delayed(const Duration(milliseconds: 100));

      expect(readingBloc.state.wpm, 500);
    });

    test('Mode setting and WPM setting are independent', () async {
      readingBloc.add(LoadDocumentEvent(['Test paragraph.']));
      await Future.delayed(const Duration(milliseconds: 100));

      readingBloc.add(SetWpmEvent(500));
      await Future.delayed(const Duration(milliseconds: 100));

      readingBloc.add(ToggleReadingModeEvent(ReadingMode.focus));
      await Future.delayed(const Duration(milliseconds: 100));

      expect(readingBloc.state.wpm, 500);
      expect(readingBloc.state.readingMode, ReadingMode.focus);
    });
  });

  group('ORP Calculation Tests', () {
    test('ORP index calculation follows the anchor spec', () {
      expect(FocusReaderView.calculateOrpIndex('a'), 0);
      expect(FocusReaderView.calculateOrpIndex('read'), 1);
      expect(FocusReaderView.calculateOrpIndex('reading'), 2);
      expect(FocusReaderView.calculateOrpIndex('production'), 3);
      expect(FocusReaderView.calculateOrpIndex('internationally'), 4);
    });

    test('Natural delay weights punctuation and long words', () {
      final shortPlain = ReadingEngineBloc.computeNaturalDelayMs(
        word: 'go',
        wpm: 300,
        mode: ReadingMode.teleprompter,
      );
      final longWord = ReadingEngineBloc.computeNaturalDelayMs(
        word: 'international',
        wpm: 300,
        mode: ReadingMode.teleprompter,
      );
      final sentenceEnd = ReadingEngineBloc.computeNaturalDelayMs(
        word: 'pause.',
        wpm: 300,
        mode: ReadingMode.teleprompter,
      );

      expect(longWord, greaterThan(shortPlain));
      expect(sentenceEnd, greaterThan(longWord));
    });
  });
}
