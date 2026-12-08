/// Base URL of the Django REST Framework backend.
///
/// Defaults to the deployed PWS backend
/// (`https://muhammad-fachri54-caloreat.pws.cs.ui.ac.id`).
/// Override with `--dart-define=API_BASE_URL=http://10.0.2.2:8000` for Android
/// emulator local development, or
/// `--dart-define=API_BASE_URL=http://localhost:8000` on Chrome/Web.
const String apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://muhammad-fachri54-caloreat.pws.cs.ui.ac.id',
);
