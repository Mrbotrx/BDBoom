class AppVersion implements Comparable<AppVersion> {
  const AppVersion(this.major, this.minor, this.patch);

  final int major;
  final int minor;
  final int patch;

  factory AppVersion.parse(String raw) {
    final cleaned = raw.trim().replaceFirst(RegExp(r'^[vV]'), '').split('+').first;
    final parts = cleaned.split('-').first.split('.');
    final maj = parts.isNotEmpty ? int.tryParse(parts[0]) ?? 0 : 0;
    final min = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    final pat = parts.length > 2 ? int.tryParse(parts[2]) ?? 0 : 0;
    return AppVersion(maj, min, pat);
  }

  @override
  int compareTo(AppVersion other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    return patch.compareTo(other.patch);
  }

  bool operator >(AppVersion other) => compareTo(other) > 0;
  bool operator <(AppVersion other) => compareTo(other) < 0;

  @override
  String toString() => '$major.$minor.$patch';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AppVersion &&
        other.major == major &&
        other.minor == minor &&
        other.patch == patch;
  }

  @override
  int get hashCode => Object.hash(major, minor, patch);
}

class UpdateCheckResult {
  const UpdateCheckResult({
    required this.currentVersion,
    required this.latestVersion,
    required this.hasUpdate,
    required this.isMandatory,
    required this.releaseNotes,
    this.apkDownloadUrl,
    this.expectedSha256,
    this.apkSizeBytes = 0,
  });

  final AppVersion currentVersion;
  final AppVersion latestVersion;
  final bool hasUpdate;
  final bool isMandatory;
  final String releaseNotes;
  final String? apkDownloadUrl;
  final String? expectedSha256;
  final int apkSizeBytes;
}
