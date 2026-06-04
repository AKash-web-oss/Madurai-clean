class AppConfig {
  const AppConfig._();

  static const phpApiBaseUrl = String.fromEnvironment(
    'PHP_API_BASE_URL',
    defaultValue: 'http://10.0.2.2/clean-madurai-php/api',
  );

  static const agentApiBaseUrl = String.fromEnvironment(
    'MADU_AI_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000',
  );

  static const maduAiApiKey = String.fromEnvironment(
    'MADU_AI_API_KEY',
    defaultValue: '',
  );

  static const googleMapsEnabled = bool.fromEnvironment(
    'GOOGLE_MAPS_ENABLED',
    defaultValue: false,
  );

  static const firebaseSyncEnabled = bool.fromEnvironment(
    'FIREBASE_SYNC_ENABLED',
    defaultValue: false,
  );

  static const agentRuntimeEnabled = bool.fromEnvironment(
    'AGENT_RUNTIME_ENABLED',
    defaultValue: true,
  );

  static const agentUsePhpProxy = bool.fromEnvironment(
    'AGENT_USE_PHP_PROXY',
    defaultValue: false,
  );
}
