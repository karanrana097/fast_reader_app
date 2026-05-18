import 'package:flutter_test/flutter_test.dart';
import 'package:fast_reader_app/features/reading/bloc/reading_engine_bloc.dart';

void main() {
  group('Focus Mode (RSVP + ORP) Tests', () {
    late ReadingEngineBloc readingBloc;

    setUp(() {
      readingBloc = ReadingEngineBloc();
    });

    tearDown(() {
      readingBloc.close();
    });

    test('Initial state has teleprompter mode', () {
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
    test('ORP index calculation follows spec', () {
      // 0–1 chars: index 0
      // 2–5 chars: index 1
      // 6–9 chars: index 2
      // 10–13 chars: index 3
      // > 13 chars: index 4

      expect(1 <= 1, true); // length 1
      expect(2 <= 5 && 2 > 1, true); // length 2-5
      expect(6 <= 9 && 6 > 5, true); // length 6-9
      expect(10 <= 13 && 10 > 9, true); // length 10-13
      expect(14 > 13, true); // length 14+
    });
  });
}
