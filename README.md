# Fast Reader App ⚡📖

A high-performance speed-reading mobile application built with Flutter. It implements two distinct reading modes—**Teleprompter Mode** and **Focus (RSVP) Mode**—using an intelligent, dynamic natural delay timing system and Optimal Recognition Point (ORP) formatting.

---

## 🚀 Key Features

*   **Diverse File Ingestion:** Import and read plain text files (`.txt`) and Microsoft Word documents (`.docx`).
*   **Intelligent Text Sanitizer:** Automatically resolves line wraps, removes page numbers, joins hyphenated breaks, and segments content into clean paragraphs.
*   **Dual Reading Modes:**
    *   **Teleprompter Mode:** Smoothly highlights the active word within its paragraph, auto-scrolling to keep it visible.
    *   **Focus (RSVP) Mode:** Flashes single words at the screen center, aligned dynamically by their Optimal Recognition Point (ORP) to minimize saccadic eye movements.
*   **Natural Delay Engine:** Adjusts word display duration dynamically based on word length, sentence boundaries (`.`, `?`, `!`), clause breaks (`,`, `;`, `:`), and selected speed (WPM).
*   **Dynamic Visual Settings:** Live adjustments for speed (150–1000 WPM), font size, line spacing, and AMOLED Dark Mode.
*   **Offline Persistence:** Store, retrieve, and delete ingested documents locally using a Hive database.

---

## 📂 Project Documentation

We have prepared comprehensive documentation files detailing the inner workings of the project:

1.  **[Architecture & System Structure](file:///Users/karanrana/Documents/projects/fast_reader_app/docs/architecture.md)**
    *   System structure, folder layout, clean architecture separation, and packages used.
2.  **[Speed Reading Engine & RSVP Algorithm](file:///Users/karanrana/Documents/projects/fast_reader_app/docs/reading_engine.md)**
    *   RSVP methodology, Optimal Recognition Point (ORP) highlighting rules, the dynamic natural delay formula, and high-fidelity Ticker-based execution.
3.  **[Ingestion & Persistence System](file:///Users/karanrana/Documents/projects/fast_reader_app/docs/ingestion_system.md)**
    *   File extractors (`.txt`, `.docx`), text sanitization rules, and Hive database local storage details.

---

## 🛠️ Getting Started

### Prerequisites
*   [Flutter SDK](https://flutter.dev/docs/get-started/install) (Stable channel)
*   Dart SDK

### Installation
1.  Clone the repository and navigate to the project root:
    ```bash
    cd fast_reader_app
    ```
2.  Install all packages and dependencies:
    ```bash
    flutter pub get
    ```
3.  Run the application on an emulator or connected device:
    ```bash
    flutter run
    ```

---

## 🧪 Testing

To run unit and widget tests (which cover RSVP state updates, ORP index math, and Natural Delay calculations):

```bash
flutter test
```
See the test suite implementations in the [test/](file:///Users/karanrana/Documents/projects/fast_reader_app/test/) folder:
*   [focus_mode_test.dart](file:///Users/karanrana/Documents/projects/fast_reader_app/test/focus_mode_test.dart) – Tests RSVP engine logic, mode toggling, WPM configuration, and custom duration multipliers.
*   [widget_test.dart](file:///Users/karanrana/Documents/projects/fast_reader_app/test/widget_test.dart) – Basic UI widgets smoke tests.
