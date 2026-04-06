part of '../../../home_page.dart';

extension _HomeChatExecutionRuntimeHelpers on _HomePageState {
  void _syncAgentRouteForSession({
    required String sessionId,
    required String agentId,
    required String channelId,
    required String model,
  }) {
    if (!mounted || channelId.trim().isEmpty) return;
    setState(() {
      final int sessionIndex =
          _sessionItems.indexWhere((_MockSession item) => item.id == sessionId);
      if (sessionIndex < 0) return;
      final _MockSession session = _sessionItems[sessionIndex];
      final int agentIndex =
          session.agents.indexWhere((_SessionAgent item) => item.id == agentId);
      if (agentIndex < 0) return;

      final _SessionAgent current = session.agents[agentIndex];
      if (current.provider == channelId && current.model == model) {
        return;
      }

      final List<_SessionAgent> nextAgents = List<_SessionAgent>.from(
        session.agents,
      );
      nextAgents[agentIndex] = _SessionAgent(
        id: current.id,
        name: current.name,
        role: current.role,
        model: model,
        avatar: current.avatar,
        avatarImageBytes: current.avatarImageBytes,
        provider: channelId,
        prompt: current.prompt,
        skillNames: current.skillNames,
      );
      _sessionItems[sessionIndex] = session.copyWith(agents: nextAgents);
    });
  }

  Future<_AgentRunResult> _runSingleAgent({
    required int index,
    required String sessionId,
    required String messageId,
    required List<_SessionMessage> sessionMessages,
    required _SessionAgent agent,
    required String stepId,
    required String executionMode,
    required String assignedTask,
    required int chainTotal,
    required List<String> upstreamOutputs,
    required String latestUserRequest,
    required int streamNonce,
  }) async {
    final DateTime start = DateTime.now();
    _markChatMessageStreaming(
      messageId: messageId,
      streamNonce: streamNonce,
    );
    try {
      final List<AiChatMessage> requestMessages = _buildAiMessagesForAgent(
        sessionMessages: sessionMessages,
        agent: agent,
        executionMode: executionMode,
        assignedTask: assignedTask,
        chainIndex: index,
        chainTotal: chainTotal,
        upstreamOutputs: upstreamOutputs,
        latestUserRequest: latestUserRequest,
      );

      final List<_AgentRuntimeConfig> runtimes =
          await _resolveAgentRuntimeConfigs(agent);
      Object? lastError;
      for (int i = 0; i < runtimes.length; i += 1) {
        final _AgentRuntimeConfig runtime = runtimes[i];
        try {
          if (runtime.channelId.trim().isNotEmpty) {
            _syncAgentRouteForSession(
              sessionId: sessionId,
              agentId: agent.id,
              channelId: runtime.channelId,
              model: runtime.model,
            );
          }

          final String replyText = await _requestAgentText(
            sessionId: sessionId,
            messageId: messageId,
            config: runtime.config,
            apiKeyOverride: runtime.apiKeyOverride,
            model: runtime.model,
            messages: requestMessages,
            latestUserRequest: latestUserRequest,
            streamNonce: streamNonce,
          );
          if (replyText.trim().isEmpty) {
            throw StateError('Model returned empty content.');
          }

          return _AgentRunResult(
            index: index,
            agent: agent,
            stepId: stepId,
            spentMs: DateTime.now().difference(start).inMilliseconds,
            replyText: replyText,
            errorText: null,
          );
        } catch (error) {
          lastError = error;
          final bool canTryNext =
              i < runtimes.length - 1 && _isChannelFailoverError(error);
          if (!canTryNext) {
            rethrow;
          }
        }
      }

      if (lastError != null) {
        throw lastError;
      }
      throw StateError('No runtime channel could be selected.');
    } catch (error) {
      return _AgentRunResult(
        index: index,
        agent: agent,
        stepId: stepId,
        spentMs: DateTime.now().difference(start).inMilliseconds,
        replyText: null,
        errorText: _formatChatError(error),
      );
    } finally {
      _unmarkChatMessageStreaming(
        messageId: messageId,
        streamNonce: streamNonce,
      );
    }
  }

  Future<String> _requestAgentText({
    required String sessionId,
    required String messageId,
    required AiProviderConfig config,
    required String? apiKeyOverride,
    required String model,
    required List<AiChatMessage> messages,
    required String latestUserRequest,
    required int streamNonce,
  }) async {
    final String firstText = await _streamAgentReplyWithRetry(
      sessionId: sessionId,
      messageId: messageId,
      config: config,
      apiKeyOverride: apiKeyOverride,
      model: model,
      messages: messages,
      streamNonce: streamNonce,
    );
    if (firstText.isNotEmpty) {
      return firstText;
    }

    final List<AiChatMessage> retryMessages = <AiChatMessage>[
      ...messages,
      AiChatMessage(
        role: 'user',
        content:
            'Please continue and provide a concrete answer for: $latestUserRequest. Do not return an empty reply.',
      ),
    ];

    final String retryText = await _streamAgentReplyWithRetry(
      sessionId: sessionId,
      messageId: messageId,
      config: config,
      apiKeyOverride: apiKeyOverride,
      model: model,
      messages: retryMessages,
      streamNonce: streamNonce,
    );
    if (retryText.isNotEmpty) {
      return retryText;
    }

    return 'No response content was generated. Please answer with at least one concrete next step for: $latestUserRequest';
  }

  Future<String> _streamAgentReplyWithRetry({
    required String sessionId,
    required String messageId,
    required AiProviderConfig config,
    required String? apiKeyOverride,
    required String model,
    required List<AiChatMessage> messages,
    required int streamNonce,
  }) async {
    try {
      return await _streamAgentReply(
        sessionId: sessionId,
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
      return _streamAgentReply(
        sessionId: sessionId,
        messageId: messageId,
        config: config,
        apiKeyOverride: apiKeyOverride,
        model: model,
        messages: messages,
        streamNonce: streamNonce,
      );
    }
  }

  Future<String> _streamAgentReply({
    required String sessionId,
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
      request: AiChatRequest(
        model: model,
        messages: messages,
      ),
    )) {
      if (!mounted || streamNonce != _chatStreamNonce) {
        break;
      }
      if (delta.isEmpty) continue;
      buffer.write(delta);
      final String content = buffer.toString();
      final DateTime now = DateTime.now();
      if (now.difference(lastFlushAt) >= frameBudget) {
        _updateMessageContent(
          sessionId: sessionId,
          messageId: messageId,
          content: content,
          tokenUsage: math.max(48, content.length * 2),
        );
        _scrollChatToBottom();
        lastFlushAt = now;
        lastFlushed = content;
      }
    }

    final String fullContent = buffer.toString().trim();
    if (mounted &&
        streamNonce == _chatStreamNonce &&
        fullContent.isNotEmpty &&
        fullContent != lastFlushed) {
      _updateMessageContent(
        sessionId: sessionId,
        messageId: messageId,
        content: fullContent,
        tokenUsage: math.max(48, fullContent.length * 2),
      );
      _scrollChatToBottom();
    }
    return fullContent;
  }

  void _applySessionState({
    required String sessionId,
    required List<_SessionMessage> messages,
    required List<_ThoughtStep> thoughtSteps,
    String? orchestratorIntent,
    String? orchestratorChain,
  }) {
    if (!mounted) return;
    setState(() {
      final int targetIndex =
          _sessionItems.indexWhere((_MockSession item) => item.id == sessionId);
      if (targetIndex < 0) return;
      final _MockSession latest = _sessionItems[targetIndex];
      _sessionItems[targetIndex] = latest.copyWith(
        messages: messages,
        thoughtSteps: thoughtSteps,
        orchestratorIntent: orchestratorIntent ?? latest.orchestratorIntent,
        orchestratorChain: orchestratorChain ?? latest.orchestratorChain,
      );
    });
  }

  List<AiChatMessage> _buildAiMessagesForAgent({
    required List<_SessionMessage> sessionMessages,
    required _SessionAgent agent,
    required String executionMode,
    required String assignedTask,
    required int chainIndex,
    required int chainTotal,
    required List<String> upstreamOutputs,
    required String latestUserRequest,
  }) {
    final List<AiChatMessage> history = sessionMessages
        .where((_SessionMessage message) =>
            message.role == 'user' || message.role == 'assistant')
        .map(
          (_SessionMessage message) => AiChatMessage(
            role: message.role == 'assistant' ? 'assistant' : 'user',
            content: message.content,
          ),
        )
        .toList(growable: true);

    final String systemPrompt = _buildAgentSystemPrompt(
      agent: agent,
      executionMode: executionMode,
      assignedTask: assignedTask,
      chainIndex: chainIndex,
      chainTotal: chainTotal,
      upstreamOutputs: upstreamOutputs,
      latestUserRequest: latestUserRequest,
    );

    return <AiChatMessage>[
      AiChatMessage(role: 'system', content: systemPrompt),
      ...history,
    ];
  }

  String _buildAgentSystemPrompt({
    required _SessionAgent agent,
    required String executionMode,
    required String assignedTask,
    required int chainIndex,
    required int chainTotal,
    required List<String> upstreamOutputs,
    required String latestUserRequest,
  }) {
    final String role =
        agent.role.trim().isEmpty ? 'assistant' : agent.role.trim();
    final String configuredTone = _extractConfiguredTone(agent.prompt);
    final String dutyTone =
        configuredTone.isEmpty ? _toneForAgentRole(role) : configuredTone;
    final String prompt = _stripBoundSkillsFromPrompt(agent.prompt).trim();
    final String boundSkillsPrompt =
        _buildAgentBoundSkillsSnapshot(agent.skillNames);
    final String task = assignedTask.trim();
    final String writablePathPrompt = _assistantWritablePathsPrompt();
    final String upstream = upstreamOutputs.isEmpty
        ? 'none'
        : upstreamOutputs.map((item) => '- $item').join('\n');

    return '''
You are an agent in a multi-agent chat.
Agent name: ${agent.name}
Responsibility: $role
Execution mode: $executionMode
Position in chain: ${chainIndex + 1}/$chainTotal
Required tone: $dutyTone
Latest user request (must address directly): $latestUserRequest
Assigned task (strict scope): ${task.isEmpty ? 'Follow your role only and do not cover other agent responsibilities.' : task}

Writable scope (read/write allowed):
$writablePathPrompt

Upstream outputs:
$upstream
${prompt.isEmpty ? '' : 'Additional config:\n$prompt'}
${boundSkillsPrompt.isEmpty ? '' : '\nBound skills (hot-updated snapshot):\n$boundSkillsPrompt'}

Output rules:
1) Give a direct, actionable result first.
2) If code is requested, provide runnable code before explanation.
3) If information is insufficient, provide a minimal executable approach and state assumptions.
4) Never return an empty response. If outside your scope, still provide a brief handoff and one concrete next step.
5) Do only your assigned task and role scope. Do not output content that belongs to other agents.
''';
  }

  String _extractConfiguredTone(String rawPrompt) {
    final String text = rawPrompt.trim();
    if (text.isEmpty) return '';

    final String compact = text
        .replaceFirst(RegExp(r'^tone\s*[:：]\s*', caseSensitive: false), '')
        .replaceFirst(RegExp(r'^style\s*[:：]\s*', caseSensitive: false), '')
        .trim();
    return compact;
  }

  String _toneForAgentRole(String role) {
    final String normalized = role.toLowerCase();
    if (normalized.contains('planner') || normalized.contains('pm')) {
      return 'structured, decision-first, and concise';
    }
    if (normalized.contains('frontend') || normalized.contains('ui')) {
      return 'design-aware, implementation-ready, and practical';
    }
    if (normalized.contains('qa') || normalized.contains('test')) {
      return 'risk-focused, precise, and verification-first';
    }
    if (normalized.contains('ops') || normalized.contains('release')) {
      return 'stable, delivery-focused, and operationally clear';
    }
    if (normalized.contains('api') || normalized.contains('backend')) {
      return 'contract-first, compatibility-conscious, and concrete';
    }
    return 'professional, concise, and responsibility-aligned';
  }

  String _clipForChain(String value) {
    final String text = value.replaceAll('\n', ' ').trim();
    if (text.length <= 120) return text;
    return '${text.substring(0, 120)}...';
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

  String _formatChatError(Object error) {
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
