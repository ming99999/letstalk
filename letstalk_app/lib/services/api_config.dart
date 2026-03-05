class ApiConfig {
  // Empty string = use relative URL (same origin as the Flutter Web host, via Caddy reverse proxy).
  // For local dev, override by building with: --dart-define=API_BASE_URL=http://localhost:8000
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );
}
