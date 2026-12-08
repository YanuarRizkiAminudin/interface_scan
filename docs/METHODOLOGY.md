# InterfaceScan methodology

## Image processing

Android uses OpenCV 4.12.0. OpenCV decodes color input with its normal EXIF orientation handling, scales the longest side to at most 640 pixels with area interpolation, then converts BGR to 8-bit grayscale.

| Metric | Calculation |
| --- | --- |
| Edge density | Canny edge pixels with thresholds 50 and 150 divided by analyzed area |
| Low-detail ratio | Fraction of 16 × 16 tiles with grayscale population variance below 80. Includes partial border tiles. |
| Global contrast | Michelson contrast, (max − min) / (max + min), with zero for a zero denominator |
| Region density | Eight-connected edge regions per 10,000 analyzed pixels |
| Mean luminance | Mean grayscale intensity on a 0–255 scale |

These measurements describe image characteristics. Local text contrast requires separate sampling. Raw comparison deltas are redesign minus original. Legacy measurements with unknown processing configuration require fresh analysis before calculating deltas.

## OCR and HCI

The Android dependency uses the bundled Google ML Kit Latin recognizer. OCR evidence contains text lines and image-coordinate bounding boxes, with confidence where available. Fresh-install offline readiness requires a dedicated verification run. Traditional Chinese requires an additional recognizer and case-study verification.

Gemini 3.6 Flash receives the screenshot and textual evaluation context after consent. The app validates references against the metric names and OCR lines included in the request. Optional suggested regions use normalized image coordinates. It proposes findings using Nielsen’s ten heuristics. The evaluator confirms severity on the 0–4 scale and records design decisions. Static evidence supports visible observations. Interaction-dependent conclusions require interaction tests.

## Double Diamond

```mermaid
flowchart LR
  Discover[Discover · define task and import screenshots] --> Define[Define · measure and review evidence]
  Define --> Develop[Develop · prioritize findings and redesign in Figma]
  Develop --> Deliver[Deliver · pair, re-analyze, assess, and export]
```
