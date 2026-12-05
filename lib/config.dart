/// Base URL of the Django REST Framework backend.
///
/// Defaults to `http://10.0.2.2:8000` (IP address of your local development
/// machine that can be called from Android emulator).
/// Override with `--dart-define=API_BASE_URL=http://localhost:8000` if you are
/// testing on Chrome/Web browser, or
/// `--dart-define=API_BASE_URL=https://muhammad-fachri54-caloreat.pws.cs.ui.ac.id`
/// when targeting the deployed PWS backend.
const String apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://10.0.2.2:8000',
);

/// Optional development auth token passed via `--dart-define=DEV_TOKEN=...`
/// for testing authenticated endpoints before `AuthState` is wired up.
const String devToken = String.fromEnvironment('DEV_TOKEN');
