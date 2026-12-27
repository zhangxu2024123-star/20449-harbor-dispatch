/// Build-time deployment environments for Harbor Dispatch.
///
/// The release pipeline passes the requested environment with
/// `--dart-define=HARBOR_ENV=<practice|staging|live>`. When the define is not
/// supplied the console runs as a local practice desk.
enum HarborEnvironment { practice, staging, live }

/// Thrown when the build was started with an environment that this release
/// does not know. Failing the boot is intentional: silently falling back to a
/// practice desk on a staging or live build would be far worse than a clear
/// diagnostic.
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

  /// Short badge shown in the masthead ("PRACTICE", "STAGING", "LIVE").
  final String label;

  /// One-line banner shown under the masthead.
  final String banner;

  /// Gateway this environment talks to. The console runs offline from the
  /// bundled board, so this is deployment metadata shown on the Deployment
  /// sheet rather than an address that is dialled at boot.
  final String gateway;

  /// Whether operational dispatch actions are enabled for this environment.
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

  /// The value of the compile-time define `HARBOR_ENV` for this build.
  static const String requestedEnvironmentKey =
      String.fromEnvironment('HARBOR_ENV', defaultValue: 'practice');

  /// Resolves a profile key. Unknown keys are a deployment error.
  static DeploymentProfile fromKey(String key) {
    switch (key.trim().toLowerCase()) {
      case 'practice':
        return practice;
      case 'staging':
        return staging;
      case 'live':
        return live;
      default:
        throw DeploymentConfigurationError(
            'Unknown HARBOR_ENV "$key". Expected practice, staging or live.');
    }
  }

  /// Resolves the profile this binary was built for.
  static DeploymentProfile fromEnvironment() => fromKey(requestedEnvironmentKey);
}
