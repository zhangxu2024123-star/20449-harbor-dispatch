/// Alternative correct environment resolution: a const lookup table, and a
/// StateError for unknown keys (the boot-failure page renders its message).
enum HarborEnvironment { practice, staging, live }

class DeploymentConfigurationError implements Exception {
  const DeploymentConfigurationError(this.message);

  final String message;

  @override
  String toString() => 'DeploymentConfigurationError: $message';
}

class DeploymentProfile {
  const DeploymentProfile({
    required this.environment,
    required this.label,
    required this.banner,
    required this.gateway,
    required this.allowDispatch,
  });

  final HarborEnvironment environment;
  final String label;
  final String banner;
  final String gateway;
  final bool allowDispatch;

  String get key => environment.name;

  static const DeploymentProfile practice = DeploymentProfile(
    environment: HarborEnvironment.practice,
    label: 'PRACTICE',
    banner: 'Practice harbour · dry-run console · no sailings are moved',
    gateway: 'https://practice.harbor-dispatch.invalid/v1',
    allowDispatch: false,
  );

  static const DeploymentProfile staging = DeploymentProfile(
    environment: HarborEnvironment.staging,
    label: 'STAGING',
    banner: 'Staging mirror · read-only rehearsal board',
    gateway: 'https://staging.harbor-dispatch.invalid/v1',
    allowDispatch: false,
  );

  static const DeploymentProfile live = DeploymentProfile(
    environment: HarborEnvironment.live,
    label: 'LIVE',
    banner: 'Live dispatch desk · Quay 9 operations',
    gateway: 'https://dispatch.harbor-dispatch.invalid/v1',
    allowDispatch: true,
  );

  static const String requestedEnvironmentKey =
      String.fromEnvironment('HARBOR_ENV', defaultValue: 'practice');

  static const Map<String, DeploymentProfile> _byKey = <String, DeploymentProfile>{
    'practice': practice,
    'staging': staging,
    'live': live,
  };

  static DeploymentProfile fromKey(String key) {
    final String normalized = key.trim().toLowerCase();
    final DeploymentProfile? profile = _byKey[normalized];
    if (profile == null) {
      throw StateError(
          'HARBOR_ENV "$key" is not a deployment profile this console knows '
          '(practice, staging, live).');
    }
    return profile;
  }

  static DeploymentProfile fromEnvironment() =>
      fromKey(const String.fromEnvironment('HARBOR_ENV', defaultValue: 'practice'));
}
