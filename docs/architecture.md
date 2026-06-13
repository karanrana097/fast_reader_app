# Architectural Overview

The **Fast Reader App** is designed using Clean Architecture principles combined with the BLoC (Business Logic Component) pattern for state management. This ensures a clean separation of concerns, scalability, and ease of testing.

## High-Level System Architecture

The application is split into core system layers and features. Each feature is self-contained and organized into `data`, `presentation`, and (optionally) `domain`/`services` layers.

```mermaid
graph TD
    App[Main Entry: main.dart] --> Ingestion[Feature: Ingestion]
    App --> Reading[Feature: Reading]
    
    subgraph Ingestion Feature
        IngPresentation[Presentation: UI & Pages] --> IngServices[Services: TextIngestionService]
        IngPresentation --> IngData[Data: LocalStorageService & Hive]
        IngServices --> IngSanitizer[Helper: TextSanitizer]
    end
    
    subgraph Reading Feature
        ReadPresentation[Presentation: Teleprompter & FocusView] --> ReadBloc[BLoC: ReadingEngineBloc]
        ReadBloc --> ReadState[State: ReadingEngineState]
        ReadBloc --> ReadEvents[Events: ReadingEngineEvent]
        ReadBloc --> Ticker[Ticker: Flutter Scheduler]
    end
```

---

## Directory Structure

Here is the structural layout of the `lib` directory:

```text
lib/
├── main.dart                               # Application entry point & service initialization
└── features/
    ├── ingestion/                          # Documents ingestion, parsing, and listing
    │   ├── data/
    │   │   ├── local_storage/
    │   │   │   └── local_storage_service.dart # Handles local persistence using Hive
    │   │   └── models/
    │   │       └── text_document.dart      # Document data model & Hive adapter definition
    │   ├── presentation/
    │   │   ├── pages/
    │   │   │   └── ingestion_page.dart     # UI for file selection, paste, and text preview
    │   │   └── widgets/
    │   │       └── file_picker_button.dart # Custom widget for native file picking
    │   └── services/
    │       └── text_ingestion_service.dart # File format extraction and text sanitization
    │
    └── reading/                            # RSVP Speed Reader and Teleprompter engine
        ├── bloc/
        │   ├── reading_engine_bloc.dart    # Logic for word ticking, speed calculations, and state
        │   ├── reading_engine_event.dart   # Events triggering engine transitions
        │   └── reading_engine_state.dart   # Current playback settings, mode, and word positions
        └── presentation/
            ├── reading_page.dart           # Core reading page (teleprompter list + bottom bar)
            └── widgets/
                └── focus_reader_view.dart  # Focus (RSVP) display showcasing highlighted ORP
```

---

## Technical Stack & Libraries

The app leverages a set of specialized libraries defined in [pubspec.yaml](file:///Users/karanrana/Documents/projects/fast_reader_app/pubspec.yaml):

| Dependency | Purpose | Details |
| :--- | :--- | :--- |
| **`flutter_bloc` / `bloc`** | State Management | Decouples UI from the reading engine's tick loop and settings changes. |
| **`hive` / `hive_flutter`** | NoSQL Storage | Lightweight and fast key-value storage used to store ingested documents. |
| **`archive`** | ZIP Archive Extraction | Used to decompress `.docx` files to parse the underlying XML content. |
| **`xml`** | XML Parser | Extracts text elements from XML files (e.g., `word/document.xml`). |
| **`path_provider` / `path`**| Local Directories | Helps locate directory paths for Hive storage and extracts file extensions. |
| **`file_picker`** | Native File Dialog | Opens native file selectors allowing `.txt`, `.pdf`, and `.docx` imports. |
| **`pdfrx` / `pdfx`** | PDF Rendering | Included for PDF loading (currently configured with manual instructions). |

---

## Feature Integration

### 1. Ingestion Feature
- **UI Screen:** [IngestionPage](file:///Users/karanrana/Documents/projects/fast_reader_app/lib/features/ingestion/presentation/pages/ingestion_page.dart) provides buttons to select files or paste text.
- **Processing:** Content is parsed by [TextIngestionService](file:///Users/karanrana/Documents/projects/fast_reader_app/lib/features/ingestion/services/text_ingestion_service.dart) and split into lists of sanitized paragraphs.
- **Persistence:** Sanitized documents can be saved locally via [LocalStorageService](file:///Users/karanrana/Documents/projects/fast_reader_app/lib/features/ingestion/data/local_storage/local_storage_service.dart).

### 2. Reading Feature
- **UI Screen:** [ReadingPage](file:///Users/karanrana/Documents/projects/fast_reader_app/lib/features/reading/presentation/reading_page.dart) provides both a scrollable teleprompter view and a focus viewer.
- **Engine Control:** Managed entirely by [ReadingEngineBloc](file:///Users/karanrana/Documents/projects/fast_reader_app/lib/features/reading/bloc/reading_engine_bloc.dart), which controls the reading rate via a high-fidelity ticker timer and adjusts word duration dynamically.
