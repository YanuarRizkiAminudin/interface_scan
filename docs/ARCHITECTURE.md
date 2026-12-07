# InterfaceScan architecture

InterfaceScan is an Android application developed using Flutter with native Android integrations where required. The Flutter entry point opens onboarding or local history. SharedPreferences stores the session index. Evaluation JSON and managed images are stored in application documents. Firebase is disabled in the evaluation path.

```mermaid
flowchart LR
  E[Evaluator] --> UI[Flutter screens]
  UI --> S[Local storage]
  UI --> CV[Android platform channel]
  CV --> O[OpenCV]
  UI --> M[ML Kit Latin OCR]
  UI -->|Explicit consent| G[Gemini API]
  UI --> R[Android share sheet]
```

A session contains screenshots, findings, and redesigns. Redesigns use the original screenshot number within the session. Findings retain their original screenshot number after removal or re-analysis. Resolution decisions use finding IDs. Old unpaired redesign paths are retained for manual recovery.
## Evaluation and redesign sequence

```mermaid
sequenceDiagram
  actor Evaluator
  participant App as Flutter application
  participant Native as OpenCV and ML Kit
  participant Gemini as Gemini API
  participant Store as Local files
  Evaluator->>App: Import and label screenshots
  App->>Store: Copy source images
  App->>Native: Analyze screenshot
  Native-->>App: Measurements and OCR results
  opt Evaluator consents
    App->>Gemini: Screenshot and evaluation context
    Gemini-->>App: Suggested findings
  end
  Evaluator->>App: Review findings and confirm severity
  App->>Store: Save evaluation
  Evaluator->>App: Pair external redesign with its original
  App->>Native: Analyze redesign
  Evaluator->>App: Assess resolution and export
```

## Data relationships

```mermaid
erDiagram
  SESSION ||--o{ SCREENSHOT : contains
  SCREENSHOT ||--o{ ANALYSIS_RUN : records
  SCREENSHOT o|--o{ FINDING : anchors
  ANALYSIS_RUN o|--o{ FINDING : generates
  SCREENSHOT ||--o| REDESIGN : pairs
  FINDING ||--o| RESOLUTION : receives
```

## Evaluator use cases

```mermaid
flowchart LR
  Evaluator --> Import[Define evaluation and import evidence]
  Evaluator --> Review[Review, edit, and rate findings]
  Evaluator --> Compare[Pair and assess a redesign]
  Evaluator --> Export[Share evaluation report]
  Compare --> Analyze[Analyze paired screenshots]
  Review --> Analyze
```

## Proposal alignment

The diagram-placement edition of the InterfaceScan Individual Project Proposal calls for native Android and a case study with external Figma redesign. The recovery branch uses Flutter with native Android OpenCV and ML Kit integrations. Supervisor acceptance of this framework remains pending. The original proposal is a historical reference.
