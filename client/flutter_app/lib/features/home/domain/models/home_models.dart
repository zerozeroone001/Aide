part of '../../home_page.dart';

bool _isPngBytes(Uint8List bytes) {
  const List<int> signature = <int>[137, 80, 78, 71, 13, 10, 26, 10];
  if (bytes.length < signature.length) return false;
  for (int i = 0; i < signature.length; i++) {
    if (bytes[i] != signature[i]) return false;
  }
  return true;
}

Uint8List _sanitizePngIccProfile(Uint8List bytes) {
  if (!_isPngBytes(bytes)) return bytes;
  if (bytes.length < 8 + 12) return bytes;

  final ByteData data = bytes.buffer.asByteData(
    bytes.offsetInBytes,
    bytes.lengthInBytes,
  );
  final List<int> output = <int>[];
  output.addAll(bytes.sublist(0, 8));

  int offset = 8;
  bool removed = false;
  while (offset + 12 <= bytes.length) {
    final int length = data.getUint32(offset, Endian.big);
    final int chunkStart = offset;
    final int typeStart = offset + 4;
    final int dataStart = offset + 8;
    final int crcStart = dataStart + length;
    final int chunkEnd = crcStart + 4;
    if (chunkEnd > bytes.length) {
      return bytes;
    }

    final String type =
        String.fromCharCodes(bytes.sublist(typeStart, typeStart + 4));
    if (type != 'iCCP') {
      output.addAll(bytes.sublist(chunkStart, chunkEnd));
    } else {
      removed = true;
    }

    offset = chunkEnd;
    if (type == 'IEND') break;
  }

  if (!removed) return bytes;
  return Uint8List.fromList(output);
}

class _MenuItem {
  const _MenuItem({
    required this.icon,
    required this.title,
    this.level = 0,
  });

  final IconData icon;
  final String title;
  final int level;
}

class _ShareItem {
  const _ShareItem(this.name, this.requests);

  final String name;
  final int requests;
}

class _MockChatResponse {
  const _MockChatResponse({
    required this.id,
    required this.object,
    required this.createdAt,
    required this.sessions,
  });

  final String id;
  final String object;
  final String createdAt;
  final List<_MockSession> sessions;
}

class _MockSession {
  const _MockSession({
    required this.id,
    required this.title,
    this.conversationStyle = '\u6807\u51c6\u5bf9\u8bdd',
    required this.agents,
    this.orchestratorAgentId = '',
    this.orchestratorIntent = '',
    this.orchestratorChain = '',
    this.flowLinks = const <_FlowLinkDraft>[],
    this.flowPositions = const <String, Offset>{},
    required this.messages,
    required this.thoughtSteps,
  });

  final String id;
  final String title;
  final String conversationStyle;
  final List<_SessionAgent> agents;
  final String orchestratorAgentId;
  final String orchestratorIntent;
  final String orchestratorChain;
  final List<_FlowLinkDraft> flowLinks;
  final Map<String, Offset> flowPositions;
  final List<_SessionMessage> messages;
  final List<_ThoughtStep> thoughtSteps;

  _MockSession copyWith({
    String? id,
    String? title,
    String? conversationStyle,
    List<_SessionAgent>? agents,
    String? orchestratorAgentId,
    String? orchestratorIntent,
    String? orchestratorChain,
    List<_FlowLinkDraft>? flowLinks,
    Map<String, Offset>? flowPositions,
    List<_SessionMessage>? messages,
    List<_ThoughtStep>? thoughtSteps,
  }) {
    return _MockSession(
      id: id ?? this.id,
      title: title ?? this.title,
      conversationStyle: conversationStyle ?? this.conversationStyle,
      agents: agents ?? this.agents,
      orchestratorAgentId: orchestratorAgentId ?? this.orchestratorAgentId,
      orchestratorIntent: orchestratorIntent ?? this.orchestratorIntent,
      orchestratorChain: orchestratorChain ?? this.orchestratorChain,
      flowLinks: flowLinks ?? this.flowLinks,
      flowPositions: flowPositions ?? this.flowPositions,
      messages: messages ?? this.messages,
      thoughtSteps: thoughtSteps ?? this.thoughtSteps,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'title': title,
      'conversationStyle': conversationStyle,
      'orchestratorAgentId': orchestratorAgentId,
      'orchestratorIntent': orchestratorIntent,
      'orchestratorChain': orchestratorChain,
      'agents': agents
          .map((_SessionAgent item) => item.toJson())
          .toList(growable: false),
      'flowLinks': flowLinks
          .map((_FlowLinkDraft item) => item.toJson())
          .toList(growable: false),
      'flowPositions': <String, dynamic>{
        for (final MapEntry<String, Offset> entry in flowPositions.entries)
          entry.key: <String, dynamic>{
            'dx': entry.value.dx,
            'dy': entry.value.dy
          },
      },
      'messages': messages
          .map((_SessionMessage item) => item.toJson())
          .toList(growable: false),
      'thoughtSteps': thoughtSteps
          .map((_ThoughtStep item) => item.toJson())
          .toList(growable: false),
    };
  }

  static _MockSession fromJson(Map<String, dynamic> json) {
    final List<_SessionAgent> agents =
        (json['agents'] as List<dynamic>? ?? <dynamic>[])
            .whereType<Map<dynamic, dynamic>>()
            .map(
              (Map<dynamic, dynamic> entry) => _SessionAgent.fromJson(
                entry.map(
                  (dynamic key, dynamic value) =>
                      MapEntry<String, dynamic>(key.toString(), value),
                ),
              ),
            )
            .where((_SessionAgent item) => item.id.trim().isNotEmpty)
            .toList(growable: false);

    final List<_FlowLinkDraft> flowLinks =
        (json['flowLinks'] as List<dynamic>? ?? <dynamic>[])
            .whereType<Map<dynamic, dynamic>>()
            .map(
              (Map<dynamic, dynamic> entry) => _FlowLinkDraft.fromJson(
                entry.map(
                  (dynamic key, dynamic value) =>
                      MapEntry<String, dynamic>(key.toString(), value),
                ),
              ),
            )
            .toList(growable: false);

    final Map<String, Offset> flowPositions = <String, Offset>{};
    final dynamic positionRaw = json['flowPositions'];
    if (positionRaw is Map<dynamic, dynamic>) {
      for (final MapEntry<dynamic, dynamic> entry in positionRaw.entries) {
        final dynamic value = entry.value;
        if (value is! Map<dynamic, dynamic>) continue;
        final double dx = double.tryParse(value['dx']?.toString() ?? '') ?? 0;
        final double dy = double.tryParse(value['dy']?.toString() ?? '') ?? 0;
        flowPositions[entry.key.toString()] = Offset(dx, dy);
      }
    }

    final List<_SessionMessage> messages =
        (json['messages'] as List<dynamic>? ?? <dynamic>[])
            .whereType<Map<dynamic, dynamic>>()
            .map(
              (Map<dynamic, dynamic> entry) => _SessionMessage.fromJson(
                entry.map(
                  (dynamic key, dynamic value) =>
                      MapEntry<String, dynamic>(key.toString(), value),
                ),
              ),
            )
            .toList(growable: false);

    final List<_ThoughtStep> thoughtSteps =
        (json['thoughtSteps'] as List<dynamic>? ?? <dynamic>[])
            .whereType<Map<dynamic, dynamic>>()
            .map(
              (Map<dynamic, dynamic> entry) => _ThoughtStep.fromJson(
                entry.map(
                  (dynamic key, dynamic value) =>
                      MapEntry<String, dynamic>(key.toString(), value),
                ),
              ),
            )
            .toList(growable: false);

    return _MockSession(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      conversationStyle:
          json['conversationStyle']?.toString() ?? '\u6807\u51c6\u5bf9\u8bdd',
      agents: agents,
      orchestratorAgentId: json['orchestratorAgentId']?.toString() ?? '',
      orchestratorIntent: json['orchestratorIntent']?.toString() ?? '',
      orchestratorChain: json['orchestratorChain']?.toString() ?? '',
      flowLinks: flowLinks,
      flowPositions: flowPositions,
      messages: messages,
      thoughtSteps: thoughtSteps,
    );
  }
}

class _SessionAgent {
  const _SessionAgent({
    required this.id,
    required this.name,
    required this.role,
    required this.model,
    required this.avatar,
    this.avatarImageBytes,
    this.provider = '',
    this.prompt = '',
    this.skillNames = const <String>[],
  });

  final String id;
  final String name;
  final String role;
  final String model;
  final String avatar;
  final Uint8List? avatarImageBytes;
  final String provider;
  final String prompt;
  final List<String> skillNames;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'role': role,
      'model': model,
      'avatar': avatar,
      'avatarImage':
          avatarImageBytes == null ? null : base64Encode(avatarImageBytes!),
      'provider': provider,
      'prompt': prompt,
      'skillNames': skillNames,
    };
  }

  static _SessionAgent fromJson(Map<String, dynamic> json) {
    Uint8List? avatarBytes;
    final String? encodedAvatar = json['avatarImage']?.toString();
    if (encodedAvatar != null && encodedAvatar.isNotEmpty) {
      try {
        avatarBytes = _sanitizePngIccProfile(base64Decode(encodedAvatar));
      } catch (_) {
        avatarBytes = null;
      }
    }
    final List<String> skillNames = (json['skillNames'] as List<dynamic>? ??
            json['skills'] as List<dynamic>? ??
            <dynamic>[])
        .map((dynamic item) => item.toString().trim())
        .where((String item) => item.isNotEmpty)
        .toSet()
        .toList(growable: false);
    final List<String> resolvedSkillNames = skillNames.isNotEmpty
        ? skillNames
        : _extractBoundSkillNamesFromPrompt(json['prompt']?.toString() ?? '');
    return _SessionAgent(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      role: json['role']?.toString() ?? '',
      model: json['model']?.toString() ?? '',
      avatar: json['avatar']?.toString() ?? 'A',
      avatarImageBytes: avatarBytes,
      provider: json['provider']?.toString() ?? '',
      prompt: json['prompt']?.toString() ?? '',
      skillNames: resolvedSkillNames,
    );
  }
}

List<String> _extractBoundSkillNamesFromPrompt(String prompt) {
  const String header = '[Bound Skills]';
  const String footer = '[End Bound Skills]';
  final String text = prompt.trim();
  if (text.isEmpty) return const <String>[];

  final int start = text.indexOf(header);
  if (start < 0) return const <String>[];
  final int end = text.indexOf(footer, start);
  if (end < 0) return const <String>[];

  final String block = text.substring(start + header.length, end).trim();
  if (block.isEmpty) return const <String>[];

  return block
      .split(RegExp(r'\r?\n'))
      .map((String line) => line.trim())
      .where((String line) => line.startsWith('- '))
      .map((String line) => line.substring(2).trim())
      .where((String line) => line.isNotEmpty)
      .toSet()
      .toList(growable: false);
}

class _SessionMessage {
  const _SessionMessage({
    required this.id,
    required this.role,
    required this.agentId,
    required this.content,
    required this.time,
    required this.tokenUsage,
    this.createdAt = '',
    List<_MessageImageAttachment>? imageAttachments,
  }) : _imageAttachments = imageAttachments;

  final String id;
  final String role;
  final String agentId;
  final String content;
  final String time;
  final int tokenUsage;
  final String createdAt;
  final List<_MessageImageAttachment>? _imageAttachments;

  List<_MessageImageAttachment> get imageAttachments =>
      _imageAttachments ?? const <_MessageImageAttachment>[];

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'role': role,
      'agentId': agentId,
      'content': content,
      'time': time,
      'tokenUsage': tokenUsage,
      'createdAt': createdAt,
      'imageAttachments': imageAttachments
          .map((_MessageImageAttachment item) => item.toJson())
          .toList(growable: false),
    };
  }

  static _SessionMessage fromJson(Map<String, dynamic> json) {
    final dynamic rawAttachments = json['imageAttachments'];
    final List<dynamic> source =
        rawAttachments is List<dynamic> ? rawAttachments : <dynamic>[];
    final List<_MessageImageAttachment> attachments = source
        .whereType<Map<dynamic, dynamic>>()
        .map(
          (Map<dynamic, dynamic> entry) => _MessageImageAttachment.fromJson(
            entry.map(
              (dynamic key, dynamic value) =>
                  MapEntry<String, dynamic>(key.toString(), value),
            ),
          ),
        )
        .where((_MessageImageAttachment item) => item.bytes.isNotEmpty)
        .toList(growable: false);

    return _SessionMessage(
      id: json['id']?.toString() ?? '',
      role: json['role']?.toString() ?? 'assistant',
      agentId: json['agentId']?.toString() ?? '',
      content: json['content']?.toString() ?? '',
      time: json['time']?.toString() ?? '',
      tokenUsage: int.tryParse(json['tokenUsage']?.toString() ?? '') ?? 0,
      createdAt: json['createdAt']?.toString() ?? '',
      imageAttachments: attachments,
    );
  }
}

class _MessageImageAttachment {
  const _MessageImageAttachment({
    required this.name,
    required this.mimeType,
    required this.bytes,
  });

  final String name;
  final String mimeType;
  final Uint8List bytes;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'name': name,
      'mimeType': mimeType,
      'bytes': base64Encode(bytes),
    };
  }

  static _MessageImageAttachment fromJson(Map<String, dynamic> json) {
    final String encoded = json['bytes']?.toString() ?? '';
    Uint8List bytes = Uint8List(0);
    if (encoded.isNotEmpty) {
      try {
        bytes = _sanitizePngIccProfile(base64Decode(encoded));
      } catch (_) {
        bytes = Uint8List(0);
      }
    }

    return _MessageImageAttachment(
      name: json['name']?.toString() ?? 'image',
      mimeType: json['mimeType']?.toString() ?? 'image/png',
      bytes: bytes,
    );
  }
}

class _ThoughtStep {
  const _ThoughtStep({
    required this.id,
    required this.agentId,
    required this.title,
    required this.detail,
    required this.status,
    required this.duration,
  });

  final String id;
  final String agentId;
  final String title;
  final String detail;
  final String status;
  final String duration;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'agentId': agentId,
      'title': title,
      'detail': detail,
      'status': status,
      'duration': duration,
    };
  }

  static _ThoughtStep fromJson(Map<String, dynamic> json) {
    return _ThoughtStep(
      id: json['id']?.toString() ?? '',
      agentId: json['agentId']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      detail: json['detail']?.toString() ?? '',
      status: json['status']?.toString() ?? 'waiting',
      duration: json['duration']?.toString() ?? '--',
    );
  }
}

class _ChatMessage {
  const _ChatMessage({
    required this.role,
    required this.content,
    required this.time,
    required this.model,
    required this.provider,
    required this.agentName,
    required this.avatar,
    this.avatarImageBytes,
    required this.tokenCount,
    this.imageAttachments = const <_MessageImageAttachment>[],
  });

  final String role;
  final String content;
  final String time;
  final String model;
  final String provider;
  final String agentName;
  final String avatar;
  final Uint8List? avatarImageBytes;
  final int tokenCount;
  final List<_MessageImageAttachment> imageAttachments;
}

class _NewSessionDraft {
  const _NewSessionDraft({
    required this.title,
    required this.conversationStyle,
    required this.agents,
    required this.orchestratorAgentDraftId,
    required this.flowLinks,
    required this.flowPositions,
  });

  final String title;
  final String conversationStyle;
  final List<_NewAgentDraft> agents;
  final String orchestratorAgentDraftId;
  final List<_FlowLinkDraft> flowLinks;
  final Map<String, Offset> flowPositions;
}

class _NewAgentDraft {
  _NewAgentDraft({
    required this.draftId,
    required this.name,
    required this.avatar,
    required this.avatarImageBytes,
    required this.provider,
    required this.model,
    required this.duty,
    required this.prompt,
    required this.skillNames,
  });

  final String draftId;
  String name;
  String avatar;
  Uint8List? avatarImageBytes;
  String provider;
  String model;
  String duty;
  String prompt;
  List<String> skillNames;

  _NewAgentDraft copy() {
    return _NewAgentDraft(
      draftId: draftId,
      name: name,
      avatar: avatar,
      avatarImageBytes: avatarImageBytes,
      provider: provider,
      model: model,
      duty: duty,
      prompt: prompt,
      skillNames: List<String>.from(skillNames),
    );
  }
}

class _FlowLinkDraft {
  const _FlowLinkDraft({
    required this.fromId,
    required this.toId,
  });

  final String fromId;
  final String toId;

  _FlowLinkDraft copy() {
    return _FlowLinkDraft(fromId: fromId, toId: toId);
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{'fromId': fromId, 'toId': toId};
  }

  static _FlowLinkDraft fromJson(Map<String, dynamic> json) {
    return _FlowLinkDraft(
      fromId: json['fromId']?.toString() ?? '',
      toId: json['toId']?.toString() ?? '',
    );
  }
}

class _PendingAttachment {
  const _PendingAttachment({
    required this.name,
    required this.bytes,
    required this.extension,
    required this.isImage,
  });

  final String name;
  final Uint8List? bytes;
  final String extension;
  final bool isImage;
}

class _TaskItem {
  const _TaskItem({
    required this.id,
    required this.name,
    required this.vendor,
    required this.model,
    required this.checklist,
    required this.description,
    required this.runAt,
    required this.status,
    required this.colorValue,
  });

  final String id;
  final String name;
  final String vendor;
  final String model;
  final String checklist;
  final String description;
  final String runAt;
  final String status;
  final int colorValue;

  _TaskItem copyWith({
    String? id,
    String? name,
    String? vendor,
    String? model,
    String? checklist,
    String? description,
    String? runAt,
    String? status,
    int? colorValue,
  }) {
    return _TaskItem(
      id: id ?? this.id,
      name: name ?? this.name,
      vendor: vendor ?? this.vendor,
      model: model ?? this.model,
      checklist: checklist ?? this.checklist,
      description: description ?? this.description,
      runAt: runAt ?? this.runAt,
      status: status ?? this.status,
      colorValue: colorValue ?? this.colorValue,
    );
  }
}

class _TaskExecutionRecord {
  const _TaskExecutionRecord(this.time, this.status, this.detail);

  final String time;
  final String status;
  final String detail;
}

enum _ModelAccessStatus {
  connected,
  planned,
  disconnected,
}

class _ModelVendor {
  const _ModelVendor({
    required this.rank,
    required this.logoText,
    required this.name,
    required this.status,
  });

  final int rank;
  final String logoText;
  final String name;
  final _ModelAccessStatus status;

  _ModelVendor copyWith({
    int? rank,
    String? logoText,
    String? name,
    _ModelAccessStatus? status,
  }) {
    return _ModelVendor(
      rank: rank ?? this.rank,
      logoText: logoText ?? this.logoText,
      name: name ?? this.name,
      status: status ?? this.status,
    );
  }
}

class _ModelStatusStyle {
  const _ModelStatusStyle({
    required this.label,
    required this.fg,
    required this.bg,
  });

  final String label;
  final Color fg;
  final Color bg;
}

enum _ModelMonitorStatus {
  normal,
  warning,
  down,
}

class _ModelMonitorItem {
  const _ModelMonitorItem({
    required this.provider,
    required this.model,
    required this.status,
    required this.latencyMs,
  });

  final String provider;
  final String model;
  final _ModelMonitorStatus status;
  final int latencyMs;

  _ModelMonitorItem copyWith({
    String? provider,
    String? model,
    _ModelMonitorStatus? status,
    int? latencyMs,
  }) {
    return _ModelMonitorItem(
      provider: provider ?? this.provider,
      model: model ?? this.model,
      status: status ?? this.status,
      latencyMs: latencyMs ?? this.latencyMs,
    );
  }
}

enum _ModelChannelType {
  openAi,
  midjourneyProxy,
  midjourneyProxyPlus,
  sunoApi,
  ollama,
  anthropicClaude,
  awsClaude,
  custom,
}

extension _ModelChannelTypeX on _ModelChannelType {
  String get storageKey => name;

  String get label {
    switch (this) {
      case _ModelChannelType.openAi:
        return 'OpenAI';
      case _ModelChannelType.midjourneyProxy:
        return 'Midjourney Proxy';
      case _ModelChannelType.midjourneyProxyPlus:
        return 'Midjourney Proxy Plus';
      case _ModelChannelType.sunoApi:
        return 'Suno API';
      case _ModelChannelType.ollama:
        return 'Ollama';
      case _ModelChannelType.anthropicClaude:
        return 'Anthropic Claude';
      case _ModelChannelType.awsClaude:
        return 'AWS Claude';
      case _ModelChannelType.custom:
        return 'Custom';
    }
  }

  static _ModelChannelType fromStorageKey(String key) {
    return _ModelChannelType.values.firstWhere(
      (_ModelChannelType item) => item.storageKey == key,
      orElse: () => _ModelChannelType.openAi,
    );
  }
}

class _ModelChannelModel {
  const _ModelChannelModel({
    required this.name,
    this.status = _ModelMonitorStatus.warning,
    this.latencyMs,
  });

  final String name;
  final _ModelMonitorStatus status;
  final int? latencyMs;

  _ModelChannelModel copyWith({
    String? name,
    _ModelMonitorStatus? status,
    int? latencyMs,
    bool clearLatency = false,
  }) {
    return _ModelChannelModel(
      name: name ?? this.name,
      status: status ?? this.status,
      latencyMs: clearLatency ? null : (latencyMs ?? this.latencyMs),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'name': name,
      'status': status.name,
      'latencyMs': latencyMs,
    };
  }

  static _ModelChannelModel fromJson(Map<String, dynamic> json) {
    final String statusKey = json['status']?.toString() ?? '';
    final _ModelMonitorStatus status = _ModelMonitorStatus.values.firstWhere(
      (_ModelMonitorStatus item) => item.name == statusKey,
      orElse: () => _ModelMonitorStatus.warning,
    );
    final int? latency = int.tryParse(json['latencyMs']?.toString() ?? '');
    return _ModelChannelModel(
      name: json['name']?.toString() ?? '',
      status: status,
      latencyMs: latency,
    );
  }
}

class _ModelChannel {
  const _ModelChannel({
    required this.id,
    required this.type,
    required this.name,
    required this.apiBaseUrl,
    required this.models,
  });

  final String id;
  final _ModelChannelType type;
  final String name;
  final String apiBaseUrl;
  final List<_ModelChannelModel> models;

  _ModelChannel copyWith({
    String? id,
    _ModelChannelType? type,
    String? name,
    String? apiBaseUrl,
    List<_ModelChannelModel>? models,
  }) {
    return _ModelChannel(
      id: id ?? this.id,
      type: type ?? this.type,
      name: name ?? this.name,
      apiBaseUrl: apiBaseUrl ?? this.apiBaseUrl,
      models: models ?? this.models,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'type': type.storageKey,
      'name': name,
      'apiBaseUrl': apiBaseUrl,
      'models': models
          .map((_ModelChannelModel item) => item.toJson())
          .toList(growable: false),
    };
  }

  static _ModelChannel fromJson(Map<String, dynamic> json) {
    final List<_ModelChannelModel> models =
        (json['models'] as List<dynamic>? ?? <dynamic>[])
            .whereType<Map<dynamic, dynamic>>()
            .map(
              (Map<dynamic, dynamic> entry) => _ModelChannelModel.fromJson(
                entry.map(
                  (dynamic key, dynamic value) =>
                      MapEntry<String, dynamic>(key.toString(), value),
                ),
              ),
            )
            .where((_ModelChannelModel item) => item.name.trim().isNotEmpty)
            .toList(growable: false);

    return _ModelChannel(
      id: json['id']?.toString() ?? '',
      type: _ModelChannelTypeX.fromStorageKey(json['type']?.toString() ?? ''),
      name: json['name']?.toString() ?? '',
      apiBaseUrl: json['apiBaseUrl']?.toString() ?? '',
      models: models,
    );
  }
}

class _ModelRouteCandidate {
  const _ModelRouteCandidate({
    required this.channel,
    required this.model,
    required this.apiKey,
  });

  final _ModelChannel channel;
  final _ModelChannelModel model;
  final String apiKey;
}

int _modelStatusPriority(_ModelMonitorStatus status) {
  switch (status) {
    case _ModelMonitorStatus.normal:
      return 0;
    case _ModelMonitorStatus.warning:
      return 1;
    case _ModelMonitorStatus.down:
      return 2;
  }
}

_ModelChannelModel? _findModelEntryInChannel(
  _ModelChannel channel,
  String targetModel,
) {
  final String normalizedModel = targetModel.trim();
  if (normalizedModel.isEmpty) {
    return null;
  }
  return channel.models.cast<_ModelChannelModel?>().firstWhere(
        (_ModelChannelModel? item) =>
            item != null && item.name.trim() == normalizedModel,
        orElse: () => null,
      );
}

int _compareModelRouteCandidate(
  _ModelRouteCandidate a,
  _ModelRouteCandidate b, {
  required String preferredChannelId,
}) {
  final int statusDiff = _modelStatusPriority(a.model.status) -
      _modelStatusPriority(b.model.status);
  if (statusDiff != 0) return statusDiff;

  final int latencyA = a.model.latencyMs ?? (1 << 30);
  final int latencyB = b.model.latencyMs ?? (1 << 30);
  if (latencyA != latencyB) return latencyA - latencyB;

  final bool aPreferred =
      preferredChannelId.isNotEmpty && a.channel.id == preferredChannelId;
  final bool bPreferred =
      preferredChannelId.isNotEmpty && b.channel.id == preferredChannelId;
  if (aPreferred != bPreferred) {
    return aPreferred ? -1 : 1;
  }

  return a.channel.id.compareTo(b.channel.id);
}

Future<List<_ModelRouteCandidate>> _buildModelRouteCandidates({
  required List<_ModelChannel> channels,
  required String model,
  required Future<String?> Function(String channelId) readApiKey,
  String preferredChannelId = '',
}) async {
  final String targetModel = model.trim();
  if (targetModel.isEmpty) {
    return const <_ModelRouteCandidate>[];
  }

  final List<_ModelRouteCandidate> candidates = <_ModelRouteCandidate>[];
  for (final _ModelChannel channel in channels) {
    final _ModelChannelModel? modelEntry =
        _findModelEntryInChannel(channel, targetModel);
    if (modelEntry == null) {
      continue;
    }

    final String apiKey = (await readApiKey(channel.id) ?? '').trim();
    if (apiKey.isEmpty) {
      continue;
    }

    candidates.add(
      _ModelRouteCandidate(
        channel: channel,
        model: modelEntry,
        apiKey: apiKey,
      ),
    );
  }

  if (candidates.isEmpty) {
    return const <_ModelRouteCandidate>[];
  }

  candidates.sort(
    (_ModelRouteCandidate a, _ModelRouteCandidate b) =>
        _compareModelRouteCandidate(
      a,
      b,
      preferredChannelId: preferredChannelId.trim(),
    ),
  );

  final List<_ModelRouteCandidate> healthy = candidates
      .where((_ModelRouteCandidate item) =>
          item.model.status != _ModelMonitorStatus.down)
      .toList(growable: false);
  if (healthy.isNotEmpty) {
    return healthy;
  }
  return candidates;
}

bool _isChannelFailoverError(Object error) {
  final String text = error.toString().toLowerCase();
  if (text.contains('handshakeexception')) return true;
  if (text.contains('service unavailable')) return true;
  if (text.contains('connection terminated')) return true;
  if (text.contains('connection reset')) return true;

  if (error is! DioException) {
    return false;
  }

  if (error.type == DioExceptionType.connectionTimeout ||
      error.type == DioExceptionType.sendTimeout ||
      error.type == DioExceptionType.receiveTimeout ||
      error.type == DioExceptionType.connectionError ||
      error.type == DioExceptionType.unknown) {
    return true;
  }

  final int statusCode = error.response?.statusCode ?? 0;
  if (statusCode == 401 ||
      statusCode == 403 ||
      statusCode == 408 ||
      statusCode == 429 ||
      statusCode >= 500) {
    return true;
  }

  final String merged =
      '${error.message ?? ''} ${error.error ?? ''}'.toLowerCase();
  return merged.contains('handshakeexception') ||
      merged.contains('connection terminated during handshake') ||
      merged.contains('service unavailable') ||
      merged.contains('timed out');
}

class _PieSlice {
  const _PieSlice({
    required this.label,
    required this.ratio,
    required this.color,
  });

  final String label;
  final double ratio;
  final Color color;
}

class _PieChartPainter extends CustomPainter {
  const _PieChartPainter({
    required this.slices,
    required this.emptyColor,
    this.hoveredIndex,
  });

  final List<_PieSlice> slices;
  final Color emptyColor;
  final int? hoveredIndex;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = math.min(size.width, size.height) / 2;
    final Paint paint = Paint()..style = PaintingStyle.fill;

    double start = -math.pi / 2;
    final List<_PieSlice> valid = slices.where((s) => s.ratio > 0).toList();
    if (valid.isEmpty) {
      paint.color = emptyColor;
      canvas.drawCircle(center, radius, paint);
      return;
    }

    for (int i = 0; i < valid.length; i++) {
      final _PieSlice slice = valid[i];
      final double sweep = slice.ratio * math.pi * 2;
      final bool hovered = hoveredIndex == i;
      final double offsetDistance = hovered ? 10 : 0;
      final double r = hovered ? radius + 4 : radius;
      final double mid = start + sweep / 2;
      final Offset shiftedCenter = Offset(
        center.dx + math.cos(mid) * offsetDistance,
        center.dy + math.sin(mid) * offsetDistance,
      );
      final Rect rect = Rect.fromCircle(center: shiftedCenter, radius: r);
      paint.color = slice.color;
      canvas.drawArc(rect, start, sweep, true, paint);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _PieChartPainter oldDelegate) {
    return oldDelegate.slices != slices ||
        oldDelegate.emptyColor != emptyColor ||
        oldDelegate.hoveredIndex != hoveredIndex;
  }
}

enum _SkillSource {
  builtIn,
  imported,
  visual,
}

class _SkillItem {
  const _SkillItem({
    required this.name,
    required this.description,
    required this.source,
    required this.updatedAt,
    required this.hasScripts,
    required this.hasReferences,
    required this.hasAssets,
    this.installedPath = '',
  });

  final String name;
  final String description;
  final _SkillSource source;
  final DateTime updatedAt;
  final bool hasScripts;
  final bool hasReferences;
  final bool hasAssets;
  final String installedPath;

  String get sourceLabel {
    switch (source) {
      case _SkillSource.builtIn:
        return '\u5185\u7f6e';
      case _SkillSource.imported:
        return '\u5bfc\u5165';
      case _SkillSource.visual:
        return '\u53ef\u89c6\u5316';
    }
  }
}

class _SkillImportIssue {
  const _SkillImportIssue({required this.message, this.isError = true});

  final String message;
  final bool isError;
}

class _SkillImportPreview {
  const _SkillImportPreview({
    required this.fileName,
    required this.name,
    required this.description,
    required this.hasScripts,
    required this.hasReferences,
    required this.hasAssets,
    required this.issues,
  });

  final String fileName;
  final String name;
  final String description;
  final bool hasScripts;
  final bool hasReferences;
  final bool hasAssets;
  final List<_SkillImportIssue> issues;

  bool get isValid =>
      issues.where((_SkillImportIssue item) => item.isError).isEmpty;
}

class _SkillDraftFile {
  const _SkillDraftFile({
    required this.path,
    required this.content,
  });

  final String path;
  final String content;

  _SkillDraftFile copyWith({
    String? path,
    String? content,
  }) {
    return _SkillDraftFile(
      path: path ?? this.path,
      content: content ?? this.content,
    );
  }
}

class _SkillEditorSeed {
  const _SkillEditorSeed({
    required this.originalName,
    required this.name,
    required this.description,
    required this.workflow,
    required this.source,
    required this.hasScripts,
    required this.hasReferences,
    required this.hasAssets,
    required this.files,
  });

  final String originalName;
  final String name;
  final String description;
  final String workflow;
  final _SkillSource source;
  final bool hasScripts;
  final bool hasReferences;
  final bool hasAssets;
  final List<_SkillDraftFile> files;
}
