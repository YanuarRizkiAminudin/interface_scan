// Central configuration for Gemini requests.

/// The Gemini model ID used for AI heuristic suggestions.
/// Change this one constant when Google releases a newer stable model.
const String kGeminiModel = 'gemini-3.6-flash';

/// Human-readable label shown in the Settings screen.
const String kGeminiModelLabel = 'Gemini 3.6 Flash (Google AI Studio)';

/// Base URL template for the Gemini generateContent endpoint.
/// Use [kGeminiModel] to build the full URL.
const String kGeminiBaseUrl =
    'https://generativelanguage.googleapis.com/v1beta/models/';
