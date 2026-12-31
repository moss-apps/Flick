/// Attribution carried by a preset or an active equalizer configuration.
///
/// Kept independent of services so persisted presets can preserve where the
/// filter values came from without importing the AutoEQ client.
class EqProvenance {
  const EqProvenance({
    this.provider,
    this.author,
    this.sourceUrl,
    this.license,
    this.details,
    this.generated = false,
    this.measurementId,
    this.targetId,
  });

  final String? provider;
  final String? author;
  final String? sourceUrl;
  final String? license;
  final String? details;
  final bool generated;
  final String? measurementId;
  final String? targetId;

  bool get isEmpty =>
      provider == null &&
      author == null &&
      sourceUrl == null &&
      license == null &&
      details == null &&
      !generated &&
      measurementId == null &&
      targetId == null;

  Map<String, dynamic> toJson() => {
    if (provider != null) 'provider': provider,
    if (author != null) 'author': author,
    if (sourceUrl != null) 'sourceUrl': sourceUrl,
    if (license != null) 'license': license,
    if (details != null) 'details': details,
    if (generated) 'generated': true,
    if (measurementId != null) 'measurementId': measurementId,
    if (targetId != null) 'targetId': targetId,
  };

  factory EqProvenance.fromJson(Map<String, dynamic> json) => EqProvenance(
    provider: json['provider'] as String?,
    author: json['author'] as String?,
    sourceUrl: json['sourceUrl'] as String?,
    license: json['license'] as String?,
    details: json['details'] as String?,
    generated: (json['generated'] as bool?) ?? false,
    measurementId: json['measurementId'] as String?,
    targetId: json['targetId'] as String?,
  );
}
