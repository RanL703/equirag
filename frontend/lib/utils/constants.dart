/// Application-wide constants
class Constants {
  // API Keys and endpoints
  static const String geminiApiEndpoint = 'https://generativelanguage.googleapis.com/v1beta/models/gemini-pro:generateContent';
  
  // Timeouts
  static const Duration apiTimeout = Duration(seconds: 30);
  static const Duration uploadTimeout = Duration(minutes: 5);

  // File constraints
  static const int maxFileSize = 100 * 1024 * 1024; // 100 MB
  static const List<String> allowedFileTypes = ['csv', 'json', 'parquet', 'xlsx'];

  // UI Constants
  static const double defaultPadding = 16.0;
  static const double defaultBorderRadius = 8.0;

  // Bias severity thresholds
  static const double criticalSeverityThreshold = 0.8;
  static const double highSeverityThreshold = 0.6;
  static const double mediumSeverityThreshold = 0.4;
}
