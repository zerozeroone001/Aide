enum AiProviderType {
  openai,
  grok,
  anthropic,
  openrouter,
  custom,
}

extension AiProviderTypeX on AiProviderType {
  String get storageKey => name;

  String get label {
    switch (this) {
      case AiProviderType.openai:
        return 'OpenAI';
      case AiProviderType.grok:
        return 'Grok';
      case AiProviderType.anthropic:
        return 'Anthropic';
      case AiProviderType.openrouter:
        return 'OpenRouter';
      case AiProviderType.custom:
        return 'Custom';
    }
  }

  String get defaultBaseUrl {
    switch (this) {
      case AiProviderType.openai:
        return 'https://api.openai.com';
      case AiProviderType.grok:
        return 'https://api.x.ai';
      case AiProviderType.anthropic:
        return 'https://api.anthropic.com';
      case AiProviderType.openrouter:
        return 'https://openrouter.ai/api';
      case AiProviderType.custom:
        return 'https://example.com';
    }
  }

  String get defaultModel {
    switch (this) {
      case AiProviderType.openai:
        return 'gpt-4.1-mini';
      case AiProviderType.grok:
        return 'grok-3-mini';
      case AiProviderType.anthropic:
        return 'claude-3-5-sonnet-latest';
      case AiProviderType.openrouter:
        return 'openai/gpt-4.1-mini';
      case AiProviderType.custom:
        return 'custom-model';
    }
  }

  static AiProviderType fromStorageKey(String key) {
    return AiProviderType.values.firstWhere(
      (AiProviderType item) => item.storageKey == key,
      orElse: () => AiProviderType.openai,
    );
  }
}
