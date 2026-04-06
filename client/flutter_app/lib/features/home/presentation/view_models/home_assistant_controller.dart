part of '../../home_page.dart';

mixin _HomeAssistantController
    on
        State<HomePage>,
        _HomeStateStore,
        _HomeAssistantWorkspaceController,
        _HomeSkillsRepositoryController {
  static const String _assistantProfileStorageKey = 'assistant.profile';
  static const String _assistantMessagesStorageKey = 'assistant.messages';
  static const int _assistantLoadMessageLimit = 120;
  static const int _assistantPersistMessageLimit = 300;
  static const int _assistantContextMessageLimit = 36;

  Future<void> _loadAssistantData() async {
    await _ensureAssistantWritableDirectories();

    final Future<Map<String, dynamic>?> profileFuture =
        _readAssistantProfilePayload();
    final Future<List<_SessionMessage>?> messagesFuture =
        _readAssistantMessagePayload(
      tailLimit: _assistantLoadMessageLimit,
    );

    final Map<String, dynamic>? profile = await profileFuture;
    if (profile != null) {
      _applyAssistantProfile(profile);
    }

    _assistantChannelId = _normalizeAssistantChannel(_assistantChannelId);
    _assistantModel = _normalizeAssistantModelChoice(_assistantModel);
    if (_assistantModel.isEmpty) {
      _assistantModel = _currentAiConfig.model.trim();
    }

    final List<_SessionMessage>? restoredMessages = await messagesFuture;
    if (restoredMessages != null) {
      _assistantMessages
        ..clear()
        ..addAll(restoredMessages);
    }

    if (_assistantMessages.isEmpty) {
      final DateTime now = DateTime.now();
      final String hh = now.hour.toString().padLeft(2, '0');
      final String mm = now.minute.toString().padLeft(2, '0');
      _assistantMessages.add(
        _SessionMessage(
          id: 'assistant_welcome_${now.millisecondsSinceEpoch}',
          role: 'assistant',
          agentId: 'assistant_profile',
          content: 'Assistant is ready. Ask anything.',
          time: '$hh:$mm',
          tokenUsage: 24,
          createdAt: now.toIso8601String(),
        ),
      );
      await _persistAssistantMessages();
    }
    _assistantRenderedMessageIds
      ..clear()
      ..addAll(
        _assistantMessages
            .map((_SessionMessage item) => item.id)
            .where((String id) => id.trim().isNotEmpty),
      );

    unawaited(_syncAssistantTaskExecutionDataSnapshot());
    _assistantInitialScrollPending = true;

    if (!mounted) return;
    setState(() {});
    _assistantJumpToBottom(retries: 10);
  }

  Future<Map<String, dynamic>?> _readAssistantProfilePayload() async {
    final dynamic filePayload = await _readAssistantWorkspaceJson(
      _HomeAssistantWorkspaceController._assistantConfigFolderKey,
      _HomeAssistantWorkspaceController._assistantProfileFileName,
    );
    final Map<String, dynamic>? fromFile = _mapPayload(filePayload);
    if (fromFile != null) {
      return fromFile;
    }

    final String? profileRaw =
        await _secureStorageService.read(_assistantProfileStorageKey);
    if (profileRaw == null || profileRaw.trim().isEmpty) {
      return null;
    }
    try {
      final dynamic decoded = jsonDecode(profileRaw);
      return _mapPayload(decoded);
    } catch (_) {
      return null;
    }
  }

  Future<List<_SessionMessage>?> _readAssistantMessagePayload({
    int? tailLimit,
  }) async {
    final dynamic filePayload = await _readAssistantWorkspaceJson(
      _HomeAssistantWorkspaceController._assistantConversationFolderKey,
      _HomeAssistantWorkspaceController._assistantMessagesFileName,
    );
    final List<_SessionMessage>? fromFile = _decodeAssistantMessages(
      filePayload,
      tailLimit: tailLimit,
    );
    if (fromFile != null) {
      return fromFile;
    }

    final String? messagesRaw =
        await _secureStorageService.read(_assistantMessagesStorageKey);
    if (messagesRaw == null || messagesRaw.trim().isEmpty) {
      return null;
    }
    try {
      final dynamic decoded = jsonDecode(messagesRaw);
      return _decodeAssistantMessages(decoded, tailLimit: tailLimit);
    } catch (_) {
      return null;
    }
  }

  void _applyAssistantProfile(Map<String, dynamic> profile) {
    _assistantNicknameController.text =
        profile['nickname']?.toString().trim().isEmpty ?? true
            ? _assistantNicknameController.text
            : profile['nickname'].toString();
    _assistantIdentityController.text =
        profile['identity']?.toString().trim().isEmpty ?? true
            ? _assistantIdentityController.text
            : profile['identity'].toString();
    _assistantAppearanceController.text =
        profile['appearance']?.toString().trim().isEmpty ?? true
            ? _assistantAppearanceController.text
            : profile['appearance'].toString();
    _assistantPersonalityController.text =
        profile['personality']?.toString().trim().isEmpty ?? true
            ? _assistantPersonalityController.text
            : profile['personality'].toString();
    _assistantStyleController.text =
        (profile['dialogue_style'] ?? profile['style'])
                    ?.toString()
                    .trim()
                    .isEmpty ??
                true
            ? _assistantStyleController.text
            : (profile['dialogue_style'] ?? profile['style']).toString();
    _assistantSystemPromptController.text =
        (profile['system_prompt'] ?? profile['base_prompt'])
                    ?.toString()
                    .trim()
                    .isEmpty ??
                true
            ? _assistantSystemPromptController.text
            : (profile['system_prompt'] ?? profile['base_prompt']).toString();
    _assistantChannelId = profile['channel_id']?.toString() ??
        profile['channelId']?.toString() ??
        '';
    _assistantModel = profile['model']?.toString() ?? '';

    final String encodedAvatar = profile['avatar_base64']?.toString() ??
        profile['avatar']?.toString() ??
        '';
    if (encodedAvatar.isEmpty) {
      _assistantAvatarBytes = null;
      return;
    }

    try {
      _assistantAvatarBytes =
          _sanitizePngIccProfile(base64Decode(encodedAvatar));
    } catch (_) {
      _assistantAvatarBytes = null;
    }
  }

  Map<String, dynamic>? _mapPayload(dynamic value) {
    if (value is! Map<dynamic, dynamic>) {
      return null;
    }
    return value.map(
      (dynamic key, dynamic item) =>
          MapEntry<String, dynamic>(key.toString(), item),
    );
  }

  List<_SessionMessage>? _decodeAssistantMessages(
    dynamic value, {
    int? tailLimit,
  }) {
    if (value is! List<dynamic>) {
      return null;
    }
    final List<dynamic> source = value;
    final int total = source.length;
    final int start = tailLimit == null || tailLimit <= 0 || tailLimit >= total
        ? 0
        : total - tailLimit;

    return source
        .skip(start)
        .whereType<Map<dynamic, dynamic>>()
        .map(
          (Map<dynamic, dynamic> entry) => _SessionMessage.fromJson(
            entry.map(
              (dynamic key, dynamic item) =>
                  MapEntry<String, dynamic>(key.toString(), item),
            ),
          ),
        )
        .toList(growable: false);
  }

  String _normalizeAssistantChannel(String raw) {
    if (_modelChannels.isEmpty) return '';
    final String value = raw.trim();
    if (value.isEmpty) return _modelChannels.first.id;

    final _ModelChannel? matched =
        _modelChannels.cast<_ModelChannel?>().firstWhere(
              (_ModelChannel? channel) =>
                  channel != null && channel.id == value,
              orElse: () => null,
            );
    if (matched != null) return matched.id;

    return _modelChannels.first.id;
  }

  _ModelChannel? _assistantChannelById(String channelId) {
    if (channelId.trim().isEmpty) return null;
    return _modelChannels.cast<_ModelChannel?>().firstWhere(
          (_ModelChannel? item) => item?.id == channelId,
          orElse: () => null,
        );
  }

  List<_ModelChannelModel> _assistantOrderedModelEntriesForChannel(
    String channelId, {
    String preferredModel = '',
  }) {
    final _ModelChannel? channel = _assistantChannelById(channelId);
    if (channel == null) {
      return const <_ModelChannelModel>[];
    }

    final String preferred = preferredModel.trim();
    final List<_ModelChannelModel> entries = channel.models
        .where((_ModelChannelModel item) => item.name.trim().isNotEmpty)
        .map(
          (_ModelChannelModel item) => _ModelChannelModel(
            name: item.name.trim(),
            status: item.status,
            latencyMs: item.latencyMs,
          ),
        )
        .toList(growable: false);
    if (entries.isEmpty) {
      return const <_ModelChannelModel>[];
    }

    entries.sort((_ModelChannelModel a, _ModelChannelModel b) {
      final int aPreferred = a.name == preferred ? 0 : 1;
      final int bPreferred = b.name == preferred ? 0 : 1;
      if (aPreferred != bPreferred) return aPreferred - bPreferred;
      final int statusDiff = _assistantModelStatusPriority(a.status) -
          _assistantModelStatusPriority(b.status);
      if (statusDiff != 0) return statusDiff;
      final int latencyA = a.latencyMs ?? 1 << 30;
      final int latencyB = b.latencyMs ?? 1 << 30;
      if (latencyA != latencyB) return latencyA - latencyB;
      return a.name.compareTo(b.name);
    });

    final List<_ModelChannelModel> healthy = entries
        .where((_ModelChannelModel item) =>
            item.status != _ModelMonitorStatus.down)
        .toList(growable: false);
    if (healthy.isNotEmpty) {
      return healthy;
    }
    return entries;
  }

  int _assistantModelStatusPriority(_ModelMonitorStatus status) {
    switch (status) {
      case _ModelMonitorStatus.normal:
        return 0;
      case _ModelMonitorStatus.warning:
        return 1;
      case _ModelMonitorStatus.down:
        return 2;
    }
  }

  String _normalizeAssistantModelChoice(String rawModel) {
    final String selected = rawModel.trim();
    if (_modelChannels.isEmpty) {
      return selected;
    }
    if (selected.isNotEmpty) {
      for (final _ModelChannel channel in _modelChannels) {
        final bool exists = channel.models.any(
          (_ModelChannelModel item) => item.name.trim() == selected,
        );
        if (exists) {
          return selected;
        }
      }
    }

    String bestModel = '';
    int bestStatus = 1 << 30;
    int bestLatency = 1 << 30;
    for (final _ModelChannel channel in _modelChannels) {
      for (final _ModelChannelModel item in channel.models) {
        final String name = item.name.trim();
        if (name.isEmpty) continue;
        final int status = _modelStatusPriority(item.status);
        final int latency = item.latencyMs ?? (1 << 30);
        final bool better = status < bestStatus ||
            (status == bestStatus &&
                (latency < bestLatency ||
                    (latency == bestLatency &&
                        (bestModel.isEmpty || name.compareTo(bestModel) < 0))));
        if (better) {
          bestStatus = status;
          bestLatency = latency;
          bestModel = name;
        }
      }
    }
    if (bestModel.isNotEmpty) {
      return bestModel;
    }
    return selected;
  }

  Future<void> _persistAssistantProfile() async {
    final DateTime now = DateTime.now();
    final Map<String, dynamic> payload = <String, dynamic>{
      'schema_version': '1.0.0',
      'assistant_id': 'assistant_default',
      'nickname': _assistantNicknameController.text.trim(),
      'identity': _assistantIdentityController.text.trim(),
      'appearance': _assistantAppearanceController.text.trim(),
      'personality': _assistantPersonalityController.text.trim(),
      'dialogue_style': _assistantStyleController.text.trim(),
      'style': _assistantStyleController.text.trim(),
      'system_prompt': _assistantSystemPromptController.text.trim(),
      'base_prompt': _assistantSystemPromptController.text.trim(),
      'channel_id': _assistantChannelId,
      'channelId': _assistantChannelId,
      'model': _assistantModel,
      'avatar_base64': _assistantAvatarBytes == null
          ? ''
          : base64Encode(_assistantAvatarBytes!),
      'avatar': _assistantAvatarBytes == null
          ? ''
          : base64Encode(_assistantAvatarBytes!),
      'workspace': _assistantWritableDirs,
      'created_at': now.toIso8601String(),
      'updated_at': now.toIso8601String(),
      'updatedAt': now.toIso8601String(),
    };

    await _writeAssistantWorkspaceJson(
      _HomeAssistantWorkspaceController._assistantConfigFolderKey,
      _HomeAssistantWorkspaceController._assistantProfileFileName,
      payload,
    );

    await _secureStorageService.write(
      _assistantProfileStorageKey,
      jsonEncode(payload),
    );
  }

  Future<void> _persistAssistantMessages() async {
    _compactAssistantMessageHistory();
    final List<Map<String, dynamic>> messages = _assistantMessages
        .map((_SessionMessage message) => message.toJson())
        .toList(growable: false);

    await _writeAssistantWorkspaceJson(
      _HomeAssistantWorkspaceController._assistantConversationFolderKey,
      _HomeAssistantWorkspaceController._assistantMessagesFileName,
      messages,
    );

    await _secureStorageService.write(
      _assistantMessagesStorageKey,
      jsonEncode(messages),
    );
  }

  void _compactAssistantMessageHistory() {
    if (_assistantMessages.length <= _assistantPersistMessageLimit) {
      return;
    }
    final int keepFrom =
        _assistantMessages.length - _assistantPersistMessageLimit;
    final List<_SessionMessage> trimmed =
        _assistantMessages.skip(keepFrom).toList(growable: false);
    _assistantMessages
      ..clear()
      ..addAll(trimmed);
  }

  Future<void> _sendAssistantMessage() async {
    if (_sendingAssistantMessage) return;

    final String plainText = _assistantInputController.text.trim();
    if (plainText.isEmpty && _assistantPendingAttachments.isEmpty) return;

    final DateTime now = DateTime.now();
    final String hh = now.hour.toString().padLeft(2, '0');
    final String mm = now.minute.toString().padLeft(2, '0');

    final List<_PendingAttachment> sentAttachments =
        List<_PendingAttachment>.from(_assistantPendingAttachments);
    final String attachmentText =
        sentAttachments.map((_PendingAttachment item) => item.name).join(', ');

    final String content;
    if (plainText.isEmpty) {
      content = 'Attachments: $attachmentText';
    } else if (sentAttachments.isEmpty) {
      content = plainText;
    } else {
      content = 'Attachments: $attachmentText\n$plainText';
    }

    final String userMessageId = 'assistant_user_${now.microsecondsSinceEpoch}';
    _assistantMessages.add(
      _SessionMessage(
        id: userMessageId,
        role: 'user',
        agentId: 'user',
        content: content,
        time: '$hh:$mm',
        tokenUsage: math.max(24, content.length * 2),
        createdAt: now.toIso8601String(),
        imageAttachments: _assistantImageAttachments(sentAttachments),
      ),
    );
    _assistantRenderedMessageIds.add(userMessageId);

    final String replyMessageId =
        'assistant_reply_${now.microsecondsSinceEpoch}';
    _assistantMessages.add(
      _SessionMessage(
        id: replyMessageId,
        role: 'assistant',
        agentId: 'assistant_profile',
        content: '',
        time: '$hh:$mm',
        tokenUsage: 0,
        createdAt: now.toIso8601String(),
      ),
    );
    _assistantRenderedMessageIds.remove(replyMessageId);

    if (!mounted) return;
    final int streamNonce = ++_assistantStreamNonce;
    setState(() {
      _assistantInputController.clear();
      _assistantPendingAttachments.clear();
      _sendingAssistantMessage = true;
      _assistantStreamingMessageId = replyMessageId;
      _assistantSpeakingFrame = 0;
    });
    _startAssistantSpeakingAnimation();
    await _persistAssistantMessages();
    _assistantScrollToBottom();

    final String preferredChannelId =
        _normalizeAssistantChannel(_assistantChannelId);
    String selectedModel = _normalizeAssistantModelChoice(_assistantModel);
    if (selectedModel.isEmpty) {
      selectedModel = _currentAiConfig.model.trim();
    }

    _assistantChannelId = preferredChannelId;
    _assistantModel = selectedModel;

    try {
      final String? localReply =
          await _tryHandleAssistantConfigFileCommand(plainText);
      if (localReply != null) {
        await _streamAssistantTextLocally(
          messageId: replyMessageId,
          finalText: localReply,
        );
      } else {
        final String nickname = _assistantNicknameController.text.trim().isEmpty
            ? 'Assistant'
            : _assistantNicknameController.text.trim();
        final String identity = _assistantIdentityController.text.trim();
        final String appearance = _assistantAppearanceController.text.trim();
        final String personality = _assistantPersonalityController.text.trim();
        final String dialogueStyle = _assistantStyleController.text.trim();
        final String basePrompt = _assistantSystemPromptController.text.trim();
        final String writablePathPrompt = _assistantWritablePathsPrompt();

        final List<AiChatMessage> requestMessages = <AiChatMessage>[
          AiChatMessage(
            role: 'system',
            content: '''
You are the user's dedicated assistant: $nickname.
Identity (must follow): ${identity.isEmpty ? 'not set' : identity}
Appearance (persona context only): ${appearance.isEmpty ? 'not set' : appearance}
Personality (must follow): ${personality.isEmpty ? 'calm, practical, and reliable' : personality}
Conversation style (must follow): ${dialogueStyle.isEmpty ? 'professional and concise' : dialogueStyle}
Base system prompt (highest priority for tone and policy):
${basePrompt.isEmpty ? 'Give a direct answer first, then provide actionable steps.' : basePrompt}
You can read project information and configurations.
Writable data scope (only these folders are writable):
$writablePathPrompt
Writable categories:
- assistant_config: assistant profile and global assistant settings
- assistant_conversation: assistant chat cache and history
- model_data: connected model channels and model metadata
- task_data: task definitions
- task_execution_data: task execution logs and step records
- skill_data: skill metadata and draft snapshot
- projects_root/projects_code/projects_novel/projects_image/projects_other: project outputs
Installed skills snapshot (hot-updated):
${_assistantSkillCatalogPrompt()}
Output requirements:
1) Give a direct answer first.
2) If coding is requested, provide runnable code before explanation.
3) If context is missing, provide a minimal executable approach and label assumptions.
''',
          ),
          ..._assistantMessages
              .where((_SessionMessage item) =>
                  (item.role == 'user' || item.role == 'assistant') &&
                  item.id != replyMessageId)
              .skip(
                math.max(
                  0,
                  _assistantMessages
                          .where((_SessionMessage item) =>
                              (item.role == 'user' ||
                                  item.role == 'assistant') &&
                              item.id != replyMessageId)
                          .length -
                      _assistantContextMessageLimit,
                ),
              )
              .map(
                (_SessionMessage item) => AiChatMessage(
                  role: item.role == 'assistant' ? 'assistant' : 'user',
                  content: item.content,
                  imageDataUrls: item.id == userMessageId
                      ? _assistantImageDataUrls(sentAttachments)
                      : const <String>[],
                ),
              ),
        ];

        final List<_AssistantModelAttempt> attempts =
            await _assistantBuildModelAttempts(
          preferredChannelId: preferredChannelId,
          preferredModel: selectedModel,
        );

        if (attempts.isEmpty) {
          final _ModelChannel? channel =
              _assistantChannelById(preferredChannelId);
          final String? channelApiKey = channel == null
              ? null
              : await _readAssistantModelChannelApiKey(channel.id);
          if (channel != null &&
              (channelApiKey == null || channelApiKey.trim().isEmpty)) {
            throw StateError('API key is missing for channel: ${channel.name}');
          }

          final AiProviderConfig config = channel == null
              ? _currentAiConfig.copyWith(model: selectedModel)
              : AiProviderConfig(
                  type: _assistantProviderTypeForChannelType(channel.type),
                  baseUrl: channel.apiBaseUrl,
                  model: selectedModel,
                  enabled: true,
                );

          attempts.add(
            _AssistantModelAttempt(
              channel: channel,
              model: selectedModel,
              apiKey: channelApiKey,
              config: config,
            ),
          );
        }

        String streamedText = '';
        Object? lastError;
        bool responseCompleted = false;
        for (int i = 0; i < attempts.length; i += 1) {
          final _AssistantModelAttempt attempt = attempts[i];
          try {
            streamedText = await _streamAssistantModelReplyWithRetry(
              messageId: replyMessageId,
              config: attempt.config,
              apiKeyOverride: attempt.apiKey,
              model: attempt.model,
              messages: requestMessages,
              streamNonce: streamNonce,
            );

            if (streamedText.trim().isEmpty) {
              final List<AiChatMessage> retryMessages = <AiChatMessage>[
                ...requestMessages,
                const AiChatMessage(
                  role: 'user',
                  content: 'Please continue with a concrete result.',
                ),
              ];
              streamedText = await _streamAssistantModelReplyWithRetry(
                messageId: replyMessageId,
                config: attempt.config,
                apiKeyOverride: attempt.apiKey,
                model: attempt.model,
                messages: retryMessages,
                streamNonce: streamNonce,
              );
            }

            if (attempt.channel != null) {
              _assistantChannelId = attempt.channel!.id;
            }
            _assistantModel = attempt.model;
            responseCompleted = true;
            break;
          } catch (error) {
            lastError = error;
            final bool canTryNext =
                _isChannelFailoverError(error) && i < attempts.length - 1;
            if (!canTryNext) {
              rethrow;
            }
            continue;
          }
        }

        if (!responseCompleted && lastError != null) {
          throw lastError;
        }

        final String finalText = streamedText.trim();
        if (finalText.isNotEmpty) {
          _updateAssistantMessageById(
            messageId: replyMessageId,
            content: finalText,
            tokenUsage: math.max(32, finalText.length * 2),
          );
        }
      }
    } catch (error) {
      _updateAssistantMessageById(
        messageId: replyMessageId,
        content: 'Request failed: ${_formatAssistantError(error)}',
        tokenUsage: 0,
      );
    } finally {
      _assistantSpeakingTimer?.cancel();
      _assistantSpeakingTimer = null;
      if (mounted) {
        setState(() {
          _sendingAssistantMessage = false;
          _assistantStreamingMessageId = '';
          _assistantSpeakingFrame = 0;
        });
      }
      await _persistAssistantMessages();
      unawaited(_syncAssistantTaskExecutionDataSnapshot());
      _assistantScrollToBottom();
    }
  }

  Future<String> _streamAssistantModelReply({
    required String messageId,
    required AiProviderConfig config,
    required String? apiKeyOverride,
    required String model,
    required List<AiChatMessage> messages,
    required int streamNonce,
  }) async {
    final StringBuffer buffer = StringBuffer();
    const Duration frameBudget = Duration(milliseconds: 33);
    DateTime lastFlushAt = DateTime.fromMillisecondsSinceEpoch(0);
    String lastFlushed = '';
    await for (final String delta in _aiGatewayService.chatStream(
      config: config,
      apiKeyOverride: apiKeyOverride,
      request: AiChatRequest(model: model, messages: messages),
    )) {
      if (!mounted || streamNonce != _assistantStreamNonce) {
        break;
      }
      if (delta.isEmpty) continue;
      buffer.write(delta);
      final String content = buffer.toString();
      final DateTime now = DateTime.now();
      if (now.difference(lastFlushAt) >= frameBudget) {
        _updateAssistantMessageById(
          messageId: messageId,
          content: content,
          tokenUsage: math.max(24, content.length * 2),
        );
        _assistantScrollToBottom();
        lastFlushAt = now;
        lastFlushed = content;
      }
    }

    final String fullContent = buffer.toString();
    if (mounted &&
        streamNonce == _assistantStreamNonce &&
        fullContent.isNotEmpty &&
        fullContent != lastFlushed) {
      _updateAssistantMessageById(
        messageId: messageId,
        content: fullContent,
        tokenUsage: math.max(24, fullContent.length * 2),
      );
      _assistantScrollToBottom();
    }
    return fullContent;
  }

  Future<String> _streamAssistantModelReplyWithRetry({
    required String messageId,
    required AiProviderConfig config,
    required String? apiKeyOverride,
    required String model,
    required List<AiChatMessage> messages,
    required int streamNonce,
  }) async {
    try {
      return await _streamAssistantModelReply(
        messageId: messageId,
        config: config,
        apiKeyOverride: apiKeyOverride,
        model: model,
        messages: messages,
        streamNonce: streamNonce,
      );
    } catch (error) {
      if (!_isHandshakeError(error)) {
        rethrow;
      }
      await Future<void>.delayed(const Duration(milliseconds: 450));
      return _streamAssistantModelReply(
        messageId: messageId,
        config: config,
        apiKeyOverride: apiKeyOverride,
        model: model,
        messages: messages,
        streamNonce: streamNonce,
      );
    }
  }

  bool _isHandshakeError(Object error) {
    final String text = error.toString().toLowerCase();
    if (text.contains('handshakeexception')) return true;
    if (error is DioException) {
      final String merged =
          '${error.message ?? ''} ${error.error ?? ''}'.toLowerCase();
      return merged.contains('handshakeexception') ||
          merged.contains('connection terminated during handshake');
    }
    return false;
  }

  Future<List<_AssistantModelAttempt>> _assistantBuildModelAttempts({
    required String preferredChannelId,
    required String preferredModel,
  }) async {
    final List<_AssistantModelAttempt> attempts = <_AssistantModelAttempt>[];
    final String normalizedModel = preferredModel.trim();

    if (normalizedModel.isNotEmpty) {
      final List<_ModelRouteCandidate> routed =
          await _buildModelRouteCandidates(
        channels: _modelChannels,
        model: normalizedModel,
        readApiKey: _readAssistantModelChannelApiKey,
        preferredChannelId: preferredChannelId,
      );

      for (final _ModelRouteCandidate candidate in routed) {
        attempts.add(
          _AssistantModelAttempt(
            channel: candidate.channel,
            model: normalizedModel,
            apiKey: candidate.apiKey,
            config: AiProviderConfig(
              type:
                  _assistantProviderTypeForChannelType(candidate.channel.type),
              baseUrl: candidate.channel.apiBaseUrl,
              model: normalizedModel,
              enabled: true,
            ),
          ),
        );
      }
      if (attempts.isNotEmpty) {
        return attempts;
      }
    }

    final List<_ModelChannel> orderedChannels = <_ModelChannel>[
      ..._modelChannels
          .where((_ModelChannel item) => item.id == preferredChannelId),
      ..._modelChannels
          .where((_ModelChannel item) => item.id != preferredChannelId),
    ];
    final Set<String> seen = <String>{};

    for (final _ModelChannel channel in orderedChannels) {
      final String? apiKeyRaw =
          await _readAssistantModelChannelApiKey(channel.id);
      final String apiKey = apiKeyRaw?.trim() ?? '';
      if (apiKey.isEmpty) continue;

      final List<_ModelChannelModel> orderedModels =
          _assistantOrderedModelEntriesForChannel(
        channel.id,
        preferredModel: channel.id == preferredChannelId ? normalizedModel : '',
      );
      if (orderedModels.isEmpty) continue;

      final int modelLimit = channel.id == preferredChannelId ? 3 : 1;
      for (final _ModelChannelModel item in orderedModels.take(modelLimit)) {
        final String modelName = item.name.trim();
        if (modelName.isEmpty) continue;
        final String key = '${channel.id}::$modelName';
        if (!seen.add(key)) continue;
        attempts.add(
          _AssistantModelAttempt(
            channel: channel,
            model: modelName,
            apiKey: apiKey,
            config: AiProviderConfig(
              type: _assistantProviderTypeForChannelType(channel.type),
              baseUrl: channel.apiBaseUrl,
              model: modelName,
              enabled: true,
            ),
          ),
        );
      }
    }
    return attempts;
  }

  Future<void> _streamAssistantTextLocally({
    required String messageId,
    required String finalText,
  }) async {
    if (finalText.trim().isEmpty) return;
    final List<int> codePoints = finalText.runes.toList(growable: false);
    const int chunkSize = 8;

    for (int i = chunkSize; i <= codePoints.length; i += chunkSize) {
      final int end = i > codePoints.length ? codePoints.length : i;
      final String partial = String.fromCharCodes(codePoints.take(end));
      _updateAssistantMessageById(
        messageId: messageId,
        content: partial,
        tokenUsage: math.max(24, partial.length * 2),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      _assistantScrollToBottom();
    }

    if (codePoints.length % chunkSize != 0) {
      _updateAssistantMessageById(
        messageId: messageId,
        content: finalText,
        tokenUsage: math.max(24, finalText.length * 2),
      );
    }
  }

  void _updateAssistantMessageById({
    required String messageId,
    required String content,
    required int tokenUsage,
  }) {
    final int index = _assistantMessages.indexWhere(
      (_SessionMessage item) => item.id == messageId,
    );
    if (index < 0) return;
    final _SessionMessage current = _assistantMessages[index];
    _assistantMessages[index] = _SessionMessage(
      id: current.id,
      role: current.role,
      agentId: current.agentId,
      content: content,
      time: current.time,
      tokenUsage: tokenUsage,
      createdAt: current.createdAt,
      imageAttachments: current.imageAttachments,
    );
    if (!mounted) return;
    setState(() {});
  }

  void _startAssistantSpeakingAnimation() {
    _assistantSpeakingTimer?.cancel();
    _assistantSpeakingTimer = Timer.periodic(
      const Duration(milliseconds: 240),
      (Timer timer) {
        if (!mounted || _assistantStreamingMessageId.isEmpty) {
          timer.cancel();
          return;
        }
        setState(() {
          _assistantSpeakingFrame = (_assistantSpeakingFrame + 1) % 3;
        });
      },
    );
  }

  Future<String?> _tryHandleAssistantConfigFileCommand(String plainText) async {
    final String text = plainText.trim();
    if (text.isEmpty) return null;

    const List<String> readPrefixes = <String>[
      '读取配置文件 ',
      '查看配置文件 ',
      'read config ',
    ];
    for (final String prefix in readPrefixes) {
      if (text.startsWith(prefix)) {
        final String fileName = _normalizeAssistantConfigFileName(
          text.substring(prefix.length).trim(),
        );
        if (fileName.isEmpty) {
          return '请提供配置文件名，例如：读取配置文件 profile.json';
        }
        return _readAssistantConfigText(fileName);
      }
    }

    const List<String> writePrefixes = <String>[
      '编辑配置文件 ',
      '写入配置文件 ',
      'write config ',
    ];
    for (final String prefix in writePrefixes) {
      if (!text.startsWith(prefix)) {
        continue;
      }
      final String rest = text.substring(prefix.length);
      final int sep = rest.indexOf('\n');
      if (sep <= 0) {
        return '请按格式输入：编辑配置文件 profile.json\\n{...内容...}';
      }
      final String fileName =
          _normalizeAssistantConfigFileName(rest.substring(0, sep).trim());
      final String content = rest.substring(sep + 1);
      if (fileName.isEmpty) {
        return '文件名不能为空。';
      }
      return _writeAssistantConfigText(fileName, content);
    }

    return null;
  }

  String _normalizeAssistantConfigFileName(String raw) {
    String fileName = raw.trim();
    if (fileName.startsWith('assistant_config/')) {
      fileName = fileName.substring('assistant_config/'.length);
    }
    if (fileName.startsWith('assistant_config\\')) {
      fileName = fileName.substring('assistant_config\\'.length);
    }
    return fileName;
  }

  Future<String> _readAssistantConfigText(String fileName) async {
    try {
      final File file = await _assistantFileInFolder(
        _HomeAssistantWorkspaceController._assistantConfigFolderKey,
        fileName,
      );
      if (!await file.exists()) {
        return '未找到配置文件：$fileName';
      }
      final String content = await file.readAsString();
      final String preview = content.length > 8000
          ? '${content.substring(0, 8000)}\n...<truncated>'
          : content;
      return '已读取配置文件 $fileName:\n```json\n$preview\n```';
    } catch (error) {
      return '读取配置文件失败：$error';
    }
  }

  Future<String> _writeAssistantConfigText(
      String fileName, String content) async {
    try {
      final File file = await _assistantFileInFolder(
        _HomeAssistantWorkspaceController._assistantConfigFolderKey,
        fileName,
      );
      await file.writeAsString(content);
      return '已写入配置文件：$fileName';
    } catch (error) {
      return '写入配置文件失败：$error';
    }
  }

  List<_MessageImageAttachment> _assistantImageAttachments(
    List<_PendingAttachment> attachments,
  ) {
    final List<_MessageImageAttachment> items = <_MessageImageAttachment>[];
    for (final _PendingAttachment item in attachments) {
      if (!item.isImage || item.bytes == null || item.bytes!.isEmpty) {
        continue;
      }
      items.add(
        _MessageImageAttachment(
          name: item.name,
          mimeType: _assistantMimeTypeForExtension(item.extension),
          bytes: item.bytes!,
        ),
      );
    }
    return items;
  }

  List<String> _assistantImageDataUrls(List<_PendingAttachment> attachments) {
    final List<String> dataUrls = <String>[];
    for (final _PendingAttachment item in attachments) {
      if (!item.isImage || item.bytes == null || item.bytes!.isEmpty) {
        continue;
      }
      final String mimeType = _assistantMimeTypeForExtension(item.extension);
      final String encoded = base64Encode(item.bytes!);
      dataUrls.add('data:$mimeType;base64,$encoded');
    }
    return dataUrls;
  }

  String _assistantMimeTypeForExtension(String extension) {
    switch (extension.toLowerCase()) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'gif':
        return 'image/gif';
      case 'bmp':
        return 'image/bmp';
      case 'webp':
        return 'image/webp';
      case 'svg':
        return 'image/svg+xml';
      case 'png':
      default:
        return 'image/png';
    }
  }

  void _assistantScrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_assistantScrollController.hasClients) return;
      if (_assistantInitialScrollPending) {
        _assistantJumpToBottom(retries: 4);
        return;
      }
      final double target = _assistantScrollController.position.minScrollExtent;
      final double current = _assistantScrollController.position.pixels;
      if ((target - current).abs() <= 1) {
        return;
      }
      _assistantScrollController.animateTo(
        target,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  void _assistantJumpToBottom({int retries = 0}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_assistantScrollController.hasClients) {
        if (retries > 0) {
          Future<void>.delayed(
            const Duration(milliseconds: 16),
            () => _assistantJumpToBottom(retries: retries - 1),
          );
        }
        return;
      }
      final double target = _assistantScrollController.position.minScrollExtent;
      _assistantScrollController.jumpTo(target);

      if (retries > 0) {
        Future<void>.delayed(
          const Duration(milliseconds: 16),
          () => _assistantJumpToBottom(retries: retries - 1),
        );
        return;
      }
      _assistantInitialScrollPending = false;
    });
  }

  Future<String?> _readAssistantModelChannelApiKey(String channelId) {
    return _secureStorageService.read('ai.model.channel.api_key.$channelId');
  }

  AiProviderType _assistantProviderTypeForChannelType(_ModelChannelType type) {
    switch (type) {
      case _ModelChannelType.anthropicClaude:
      case _ModelChannelType.awsClaude:
        return AiProviderType.anthropic;
      case _ModelChannelType.openAi:
        return AiProviderType.openai;
      default:
        return AiProviderType.custom;
    }
  }

  String _formatAssistantError(Object error) {
    if (error is StateError) {
      return error.message;
    }
    if (error is DioException) {
      final dynamic data = error.response?.data;
      if (data is Map<dynamic, dynamic>) {
        final dynamic rootError = data['error'];
        if (rootError is Map<dynamic, dynamic>) {
          final String nested = rootError['message']?.toString() ?? '';
          if (nested.trim().isNotEmpty) {
            return nested.trim();
          }
        }
        final String message = data['message']?.toString() ?? '';
        if (message.trim().isNotEmpty) {
          return message.trim();
        }
      }
      if (error.message != null && error.message!.trim().isNotEmpty) {
        return error.message!.trim();
      }
    }
    return error.toString();
  }
}

class _AssistantModelAttempt {
  const _AssistantModelAttempt({
    required this.channel,
    required this.model,
    required this.apiKey,
    required this.config,
  });

  final _ModelChannel? channel;
  final String model;
  final String? apiKey;
  final AiProviderConfig config;
}
