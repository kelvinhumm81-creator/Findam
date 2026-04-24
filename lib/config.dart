/// App configuration values.
///
/// For the Fapshi API key, use a Dart define during build or replace the
/// default with your own key while keeping it protected.
const String fapshiApiKey = String.fromEnvironment(
  'FAPSHI_API_KEY',
  defaultValue: 'YOUR_FAPSHI_API_KEY',
);
