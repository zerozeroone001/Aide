import 'ai_provider_type.dart';

class AiProviderConfig {
  const AiProviderConfig({
    required this.type,
    required this.baseUrl,
    required this.model,
    required this.enabled,
  });

  final AiProviderType type;
  final String baseUrl;
  final String model;
  final bool enabled;

  AiProviderConfig copyWith({
    String? baseUrl,
    String? model,
    bool? enabled,
  }) {
    return AiProviderConfig(
      type: type,
      baseUrl: baseUrl ?? this.baseUrl,
      model: model ?? this.model,
      enabled: enabled ?? this.enabled,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'type': type.storageKey,
      'baseUrl': baseUrl,
      'model': model,
      'enabled': enabled,
    };
  }

  static AiProviderConfig fromJson(Map<String, dynamic> json) {
    return AiProviderConfig(
      type: AiProviderTypeX.fromStorageKey(json['type']?.toString() ?? ''),
      baseUrl: json['baseUrl']?.toString() ?? '',
      model: json['model']?.toString() ?? '',
      enabled: json['enabled'] == true,
    );
  }

  static AiProviderConfig defaults(AiProviderType type) {
    return AiProviderConfig(
      type: type,
      baseUrl: type.defaultBaseUrl,
      model: type.defaultModel,
      enabled: type == AiProviderType.openai,
    );
  }
}
