import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fast_reader_app/main.dart';
import 'package:fast_reader_app/features/ingestion/data/local_storage/local_storage_service.dart';
import 'package:fast_reader_app/features/reading/bloc/reading_engine_bloc.dart';

void main() {
  setUp(() async {
    // Set up a temporary directory for Hive to isolate data store and avoid initFlutter hangs
    final tempDir = Directory.systemTemp.createTempSync();
    await LocalStorageService().init(testPath: tempDir.path);
  });

  testWidgets('FastReader smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      BlocProvider(
        create: (_) => ReadingEngineBloc(),
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Fast Reader Studio'), findsOneWidget);
    expect(find.text('Sanitized paragraphs preview'), findsOneWidget);
  });
}
