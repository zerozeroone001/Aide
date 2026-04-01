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
  });

  final String model;
  final List<AiChatMessage> messages;
  final double? temperature;
}

class AiChatResponse {
  const AiChatResponse({
    required this.text,
    this.providerResponseId,
  });

  final String text;
  final String? providerResponseId;
}
