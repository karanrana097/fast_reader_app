# Speed Reading Engine & RSVP Algorithm

The core of the **Fast Reader App** is its high-performance reading engine. It implements two modes of speed reading: **Teleprompter Mode** and **Focus (RSVP) Mode**, with specialized pacing algorithms that mirror human reading psychology.

---

## RSVP & Optimal Recognition Point (ORP)

**RSVP (Rapid Serial Visual Presentation)** flashes single words sequentially in a fixed screen location. This prevents the natural eye movement latency (saccades) that occurs when reading sentences left-to-right.

To optimize focus, we align each word around its **Optimal Recognition Point (ORP)**, also known as the *Optimal Viewing Position*. The human eye processes a word most efficiently when looking at a specific "anchor" letter. 

### ORP Index Mapping
The anchor letter (highlighted in **red** and slightly enlarged) is determined by the length of the word:

| Core Word Length | ORP Index (0-indexed) | Example (Red = Highlight) |
| :--- | :--- | :--- |
| **0 to 1** | `0` | **a** |
| **2 to 5** | `1` | r**e**ad |
| **6 to 9** | `2` | re**a**ding |
| **10 to 13**| `3` | prod**u**ction |
| **14+** | `4` | inter**n**ationally |

### Implementation Reference
Defined in [FocusReaderView.calculateOrpIndex](file:///Users/karanrana/Documents/projects/fast_reader_app/lib/features/reading/presentation/widgets/focus_reader_view.dart#L15-L22):
```dart
static int calculateOrpIndex(String word) {
  final length = word.length;
  if (length <= 1) return 0;
  if (length <= 5) return 1;
  if (length <= 9) return 2;
  if (length <= 13) return 3;
  return 4;
}
```

---

## High-Fidelity Ticker Timing

Standard Dart `Timer` or asynchronous loops (`Future.delayed`) can suffer from drift and thread lag, resulting in stuttering and uneven reading cadences. 

The reading engine uses the **Flutter Scheduler `Ticker`** class, which fires callback functions aligned directly with the device's refresh rate (e.g., 60Hz or 120Hz). This guarantees ultra-smooth, stutter-free playback.

- **Accumulator Pattern:** The engine tracks delta times on each frame:
  ```dart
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
  ```

---

## Dynamic Natural Delay Algorithm

To create a natural and comfortable reading flow, words are not displayed for uniform lengths of time. A dynamic delay multiplier is computed based on word structure, length, and punctuation.

### Mathematical Formulation

$$\text{Delay (ms)} = \text{Base Delay} \times \text{Length Multiplier} \times \text{Punctuation Multiplier} \times \text{Mode Multiplier}$$

Where:
$$\text{Base Delay} = \frac{60,000}{\text{WPM}}$$

### 1. Length Multipliers
Longer words require more cognitive processing time.
- **Short words ($\le$ 2 chars):** `0.82` (e.g., "to", "in", "a")
- **Medium-long words ($\ge$ 7 and $<$ 10 chars):** `1.08` (e.g., "reading", "process")
- **Long words ($\ge$ 10 chars):** `1.18` (e.g., "development", "configuration")

### 2. Punctuation Multipliers
Punctuation marks indicate natural phrasing pauses.
- **Sentence Ends (`.`, `!`, `?`):** `1.80` (adds a long pause to let the sentence settle)
- **Clause Breaks (`,`, `;`, `:`):** `1.28` (adds a brief pause for grammar transitions)

### 3. Mode Multiplier
- **Focus Mode:** `1.04` (slightly slows the base timing to account for single-word flashing limits)
- **Teleprompter Mode:** `1.00`

### 4. Minimum Safety Bound
The resulting delay is clamped to a minimum of **`35ms`** to avoid excessive speed that could cause eye strain or rendering glitches.

---

## Visual Reference

In **Focus Mode**, guide ticks are placed above and below the word, pointing precisely to the column where the red ORP character sits. 

A linear gradient shader fade mask is applied to the background to keep focus strictly on the centered word, fading out elements above and below.
