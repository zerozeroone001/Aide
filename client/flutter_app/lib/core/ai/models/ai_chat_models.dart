class AiChatMessage {
  const AiChatMessage({
    required this.role,
    required this.content,
    this.imageDataUrls = const <String>[],
  });

  final String role;
  final String content;
  final List<String> imageDataUrls;

  bool get hasImages => imageDataUrls.isNotEmpty;
}

class AiChatRequest {
  const AiChatRequest({
    required this.model,
    required this.messages,
    this.temperature,
    this.maxTokens,
  });

  final String model;
  final List<AiChatMessage> messages;
  final double? temperature;
  // 模型页会用极小 maxTokens 做真实探测；普通聊天不传时仍沿用适配器默认值。
  final int? maxTokens;
}

class AiChatResponse {
  const AiChatResponse({
    required this.text,
    this.providerResponseId,
  });

  final String text;
  final String? providerResponseId;
}
