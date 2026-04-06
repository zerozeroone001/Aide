part of '../../../home_page.dart';

class _AgentRunResult {
  const _AgentRunResult({
    required this.index,
    required this.agent,
    required this.stepId,
    required this.spentMs,
    required this.replyText,
    required this.errorText,
  });

  final int index;
  final _SessionAgent agent;
  final String stepId;
  final int spentMs;
  final String? replyText;
  final String? errorText;

  bool get isSuccess => replyText != null && errorText == null;
}

class _AgentRuntimeConfig {
  const _AgentRuntimeConfig({
    required this.config,
    required this.apiKeyOverride,
    required this.model,
    this.channelId = '',
  });

  final AiProviderConfig config;
  final String? apiKeyOverride;
  final String model;
  final String channelId;
}

class _OrchestrationPlan {
  const _OrchestrationPlan({
    required this.intent,
    required this.chain,
    required this.executionMode,
    required this.selectedAgentIds,
    required this.taskHints,
    required this.dependsOn,
  });

  final String intent;
  final String chain;
  final String executionMode;
  final List<String> selectedAgentIds;
  final Map<String, String> taskHints;
  final Map<String, List<String>> dependsOn;
}

extension _HomeChatExecution on _HomePageState {
  Future<void> _sendChatMessage() async {
    if (_sendingChatMessage) return;

    final String plainText = _chatInputController.text.trim();
    if (plainText.isEmpty && _pendingAttachments.isEmpty) return;

    final int index = _selectedConversation.clamp(0, _sessionItems.length - 1);
    final _MockSession session = _sessionItems[index];
    final _SessionAgent orchestrator = _resolveOrchestratorAgent(session);
    final List<_SessionAgent> candidateAgents = _pickReplyAgents(session);

    final DateTime now = DateTime.now();
    final String hh = now.hour.toString().padLeft(2, '0');
    final String mm = now.minute.toString().padLeft(2, '0');
    final String attachmentText = _pendingAttachments
        .map((_PendingAttachment item) => item.name)
        .join(', ');

    final String content;
    if (plainText.isEmpty) {
      content = 'Attachments: $attachmentText';
    } else if (_pendingAttachments.isEmpty) {
      content = plainText;
    } else {
      content = 'Attachments: $attachmentText\n$plainText';
    }

    final _SessionMessage userMessage = _SessionMessage(
      id: 'msg_local_${now.millisecondsSinceEpoch}',
      role: 'user',
      agentId: 'user',
      content: content,
      time: '$hh:$mm',
      tokenUsage: math.max(32, (plainText.length + attachmentText.length) * 2),
      createdAt: now.toIso8601String(),
    );

    List<_SessionMessage> workingMessages = <_SessionMessage>[
      ...session.messages,
      userMessage,
    ];
    List<_ThoughtStep> workingSteps = const <_ThoughtStep>[];
    final int streamNonce = ++_chatStreamNonce;
    final String planningIntent =
        '${orchestrator.name} is understanding your request.';
    const String planningChain =
        'Analyzing flow graph, role responsibilities, and agent participation.';

    setState(() {
      _sessionItems[index] = session.copyWith(
        messages: workingMessages,
        thoughtSteps: workingSteps,
        orchestratorIntent: planningIntent,
        orchestratorChain: planningChain,
      );
      _chatInputController.clear();
      _pendingAttachments.clear();
      _sendingChatMessage = true;
      _chatStreamingMessageId = '';
      _chatStreamingMessageIds.clear();
    });

    await _persistConversationSessions();
    _scrollChatToBottom();

    final String latestUserRequest = userMessage.content.trim();

    if (candidateAgents.isEmpty) {
      _applySessionState(
        sessionId: session.id,
        messages: workingMessages,
        thoughtSteps: const <_ThoughtStep>[],
        orchestratorIntent: '${orchestrator.name} found no executable agent.',
        orchestratorChain:
            'Please add at least one execution agent in conversation settings.',
      );
      if (!mounted || streamNonce != _chatStreamNonce) return;
      setState(() {
        _sendingChatMessage = false;
        _chatStreamingMessageId = '';
        _chatStreamingMessageIds.clear();
      });
      await _persistConversationSessions();
      return;
    }

    _OrchestrationPlan plan = await _createOrchestrationPlan(
      session: session,
      orchestrator: orchestrator,
      candidates: candidateAgents,
      sessionMessages: workingMessages,
      latestUserRequest: latestUserRequest,
    );

    final Map<String, _SessionAgent> candidatesById = <String, _SessionAgent>{
      for (final _SessionAgent item in candidateAgents) item.id: item,
    };
    List<_SessionAgent> chainAgents = plan.selectedAgentIds
        .map((String id) => candidatesById[id])
        .whereType<_SessionAgent>()
        .toList(growable: false);
    if (chainAgents.isEmpty) {
      plan = _normalizeOrchestrationPlan(
        session: session,
        candidates: candidateAgents,
        plan: _buildFallbackOrchestrationPlan(
          session: session,
          candidates: candidateAgents,
          latestUserRequest: latestUserRequest,
        ),
        latestUserRequest: latestUserRequest,
      );
      chainAgents = plan.selectedAgentIds
          .map((String id) => candidatesById[id])
          .whereType<_SessionAgent>()
          .toList(growable: false);
      if (chainAgents.isEmpty) {
        chainAgents = <_SessionAgent>[candidateAgents.first];
      }
    }

    final String executionMode = plan.executionMode;
    final bool runParallel =
        executionMode == 'parallel' && chainAgents.length > 1;

    if (runParallel) {
      final List<String> stepIds = List<String>.generate(
        chainAgents.length,
        (int i) => 'step_runtime_${DateTime.now().microsecondsSinceEpoch}_$i',
      );
      final List<String> messageIds = List<String>.generate(
        chainAgents.length,
        (int i) =>
            'msg_assistant_pending_${DateTime.now().microsecondsSinceEpoch}_$i',
      );

      workingSteps = <_ThoughtStep>[
        for (int i = 0; i < chainAgents.length; i++)
          _ThoughtStep(
            id: stepIds[i],
            agentId: chainAgents[i].id,
            title: chainAgents[i].name,
            detail: plan.taskHints[chainAgents[i].id] ??
                'Parallel task ${i + 1}/${chainAgents.length}',
            status: 'running',
            duration: '--',
          ),
      ];

      final List<_SessionMessage> baseMessages = <_SessionMessage>[
        ...workingMessages,
      ];
      final DateTime placeholderTime = DateTime.now();
      final String placeholderHh =
          placeholderTime.hour.toString().padLeft(2, '0');
      final String placeholderMm =
          placeholderTime.minute.toString().padLeft(2, '0');
      workingMessages = <_SessionMessage>[
        ...workingMessages,
        for (int i = 0; i < chainAgents.length; i++)
          _SessionMessage(
            id: messageIds[i],
            role: 'assistant',
            agentId: chainAgents[i].id,
            content: '',
            time: '$placeholderHh:$placeholderMm',
            tokenUsage: 0,
            createdAt: placeholderTime.toIso8601String(),
          ),
      ];

      _applySessionState(
        sessionId: session.id,
        messages: workingMessages,
        thoughtSteps: workingSteps,
        orchestratorIntent: plan.intent,
        orchestratorChain: plan.chain,
      );
      _scrollChatToBottom();

      final List<Future<_AgentRunResult>> tasks = <Future<_AgentRunResult>>[
        for (int i = 0; i < chainAgents.length; i++)
          _runSingleAgent(
            index: i,
            sessionId: session.id,
            messageId: messageIds[i],
            sessionMessages: baseMessages,
            agent: chainAgents[i],
            stepId: stepIds[i],
            executionMode: executionMode,
            assignedTask: plan.taskHints[chainAgents[i].id] ?? '',
            chainTotal: chainAgents.length,
            upstreamOutputs: const <String>[],
            latestUserRequest: latestUserRequest,
            streamNonce: streamNonce,
          ),
      ];

      final List<_AgentRunResult> outcomes = await Future.wait(tasks);
      outcomes.sort((a, b) => a.index.compareTo(b.index));

      for (final _AgentRunResult result in outcomes) {
        final String messageId = messageIds[result.index];

        if (result.isSuccess) {
          final String text = result.replyText!;
          final int tokenUsage = math.max(48, text.length * 2);
          workingSteps = workingSteps
              .map(
                (_ThoughtStep item) => item.id == result.stepId
                    ? _ThoughtStep(
                        id: item.id,
                        agentId: item.agentId,
                        title: item.title,
                        detail: 'Completed. ${text.length} chars returned.',
                        status: 'completed',
                        duration: '${result.spentMs}ms',
                      )
                    : item,
              )
              .toList(growable: false);

          workingMessages = _replaceMessageInList(
            messages: workingMessages,
            messageId: messageId,
            content: text,
            tokenUsage: tokenUsage,
          );
        } else {
          final String error = result.errorText ?? 'Unknown error';
          workingMessages = _replaceMessageInList(
            messages: workingMessages,
            messageId: messageId,
            content: 'Request failed: $error',
            tokenUsage: 0,
          );

          workingSteps = workingSteps
              .map(
                (_ThoughtStep item) => item.id == result.stepId
                    ? _ThoughtStep(
                        id: item.id,
                        agentId: item.agentId,
                        title: item.title,
                        detail: 'Failed: $error',
                        status: 'failed',
                        duration: '${result.spentMs}ms',
                      )
                    : item,
              )
              .toList(growable: false);
        }

        _applySessionState(
          sessionId: session.id,
          messages: workingMessages,
          thoughtSteps: workingSteps,
          orchestratorIntent: plan.intent,
          orchestratorChain: plan.chain,
        );
        _scrollChatToBottom();
      }
    } else {
      final List<String> upstreamOutputs = <String>[];

      for (int i = 0; i < chainAgents.length; i++) {
        final _SessionAgent agent = chainAgents[i];
        final String stepId =
            'step_runtime_${DateTime.now().microsecondsSinceEpoch}_$i';
        final String messageId =
            'msg_assistant_pending_${DateTime.now().microsecondsSinceEpoch}_${agent.id}';
        final _ThoughtStep runningStep = _ThoughtStep(
          id: stepId,
          agentId: agent.id,
          title: agent.name,
          detail: plan.taskHints[agent.id] ??
              'Sequential task ${i + 1}/${chainAgents.length}',
          status: 'running',
          duration: '--',
        );

        final List<_SessionMessage> agentInputMessages = <_SessionMessage>[
          ...workingMessages,
        ];
        final DateTime placeholderTime = DateTime.now();
        final String placeholderHh =
            placeholderTime.hour.toString().padLeft(2, '0');
        final String placeholderMm =
            placeholderTime.minute.toString().padLeft(2, '0');
        workingMessages = <_SessionMessage>[
          ...workingMessages,
          _SessionMessage(
            id: messageId,
            role: 'assistant',
            agentId: agent.id,
            content: '',
            time: '$placeholderHh:$placeholderMm',
            tokenUsage: 0,
            createdAt: placeholderTime.toIso8601String(),
          ),
        ];

        workingSteps = <_ThoughtStep>[
          ...workingSteps.where((_ThoughtStep item) => item.id != stepId),
          runningStep,
        ];
        _applySessionState(
          sessionId: session.id,
          messages: workingMessages,
          thoughtSteps: workingSteps,
          orchestratorIntent: plan.intent,
          orchestratorChain: plan.chain,
        );
        _scrollChatToBottom();

        final _AgentRunResult result = await _runSingleAgent(
          index: i,
          sessionId: session.id,
          messageId: messageId,
          sessionMessages: agentInputMessages,
          agent: agent,
          stepId: stepId,
          executionMode: executionMode,
          assignedTask: plan.taskHints[agent.id] ?? '',
          chainTotal: chainAgents.length,
          upstreamOutputs: List<String>.from(upstreamOutputs),
          latestUserRequest: latestUserRequest,
          streamNonce: streamNonce,
        );

        if (result.isSuccess) {
          final String text = result.replyText!;
          final int tokenUsage = math.max(48, text.length * 2);
          workingSteps = workingSteps
              .map(
                (_ThoughtStep item) => item.id == stepId
                    ? _ThoughtStep(
                        id: item.id,
                        agentId: item.agentId,
                        title: item.title,
                        detail: 'Completed. ${text.length} chars returned.',
                        status: 'completed',
                        duration: '${result.spentMs}ms',
                      )
                    : item,
              )
              .toList(growable: false);

          workingMessages = _replaceMessageInList(
            messages: workingMessages,
            messageId: messageId,
            content: text,
            tokenUsage: tokenUsage,
          );
          _applySessionState(
            sessionId: session.id,
            messages: workingMessages,
            thoughtSteps: workingSteps,
            orchestratorIntent: plan.intent,
            orchestratorChain: plan.chain,
          );

          upstreamOutputs.add('${agent.name}: ${_clipForChain(text)}');
          _scrollChatToBottom();
          continue;
        }

        final String error = result.errorText ?? 'Unknown error';
        workingMessages = _replaceMessageInList(
          messages: workingMessages,
          messageId: messageId,
          content: 'Request failed: $error',
          tokenUsage: 0,
        );

        workingSteps = workingSteps
            .map(
              (_ThoughtStep item) => item.id == stepId
                  ? _ThoughtStep(
                      id: item.id,
                      agentId: item.agentId,
                      title: item.title,
                      detail: 'Failed: $error',
                      status: 'failed',
                      duration: '${result.spentMs}ms',
                    )
                  : item,
            )
            .toList(growable: false);

        _applySessionState(
          sessionId: session.id,
          messages: workingMessages,
          thoughtSteps: workingSteps,
          orchestratorIntent: plan.intent,
          orchestratorChain: plan.chain,
        );
        _scrollChatToBottom();
        break;
      }
    }

    if (!mounted || streamNonce != _chatStreamNonce) return;
    setState(() {
      _sendingChatMessage = false;
      _chatStreamingMessageId = '';
      _chatStreamingMessageIds.clear();
    });
    await _persistConversationSessions();
  }

  Future<_OrchestrationPlan> _createOrchestrationPlan({
    required _MockSession session,
    required _SessionAgent orchestrator,
    required List<_SessionAgent> candidates,
    required List<_SessionMessage> sessionMessages,
    required String latestUserRequest,
  }) async {
    final _OrchestrationPlan fallback = _buildFallbackOrchestrationPlan(
      session: session,
      candidates: candidates,
      latestUserRequest: latestUserRequest,
    );
    if (candidates.isEmpty) return fallback;

    try {
      final List<_AgentRuntimeConfig> runtimes =
          await _resolveAgentRuntimeConfigs(orchestrator);
      if (runtimes.isEmpty) {
        return fallback;
      }
      final _AgentRuntimeConfig runtime = runtimes.first;
      if (runtime.channelId.trim().isNotEmpty) {
        _syncAgentRouteForSession(
          sessionId: session.id,
          agentId: orchestrator.id,
          channelId: runtime.channelId,
          model: runtime.model,
        );
      }
      final Map<String, _SessionAgent> candidatesById = <String, _SessionAgent>{
        for (final _SessionAgent item in candidates) item.id: item,
      };

      final List<_SessionMessage> relevant = sessionMessages
          .where(
            (_SessionMessage item) =>
                item.role == 'user' || candidatesById.containsKey(item.agentId),
          )
          .toList(growable: false);
      final List<_SessionMessage> recent = relevant.length > 8
          ? relevant.sublist(relevant.length - 8)
          : relevant;
      final String historyText = recent
          .map(
            (_SessionMessage item) => item.role == 'user'
                ? 'user: ${item.content}'
                : '${candidatesById[item.agentId]?.name ?? item.agentId}: ${item.content}',
          )
          .join('\n');
      final String flowText = _buildFlowDescription(
        session: session,
        candidatesById: candidatesById,
      );
      final String agentText = candidates
          .map(
            (_SessionAgent item) =>
                '- id=${item.id}, name=${item.name}, role=${item.role}, prompt=${item.prompt.trim().isEmpty ? 'none' : item.prompt.trim()}',
          )
          .join('\n');

      final AiChatResponse response = await _aiGatewayService.chat(
        config: runtime.config,
        apiKeyOverride: runtime.apiKeyOverride,
        request: AiChatRequest(
          model: runtime.model,
          messages: <AiChatMessage>[
            const AiChatMessage(
              role: 'system',
              content:
                  'You are the main orchestration agent. You never answer the user directly. You only create a dispatch plan for execution agents.',
            ),
            AiChatMessage(
              role: 'user',
              content: '''
User request:
$latestUserRequest

Conversation style:
${session.conversationStyle}

Configured execution-agent roster:
$agentText

Configured collaboration flow:
$flowText

Recent context:
${historyText.isEmpty ? 'none' : historyText}

Return strict JSON only:
{
  "intent": "one concise sentence",
  "chain": "how you selected and ordered agents",
  "execution_mode": "single|sequential|parallel",
  "selected_agents": [
    {"agent_id":"...", "task":"...", "depends_on":["..."]},
    {"agent_id":"...", "task":"...", "depends_on":["..."]}
  ]
}

Rules:
- agent_id must come from the configured roster.
- obey collaboration flow and role responsibilities.
- if two agents both receive input directly from user, treat them as parallel (no implicit dependency).
- if user explicitly assigns roles, honor that first.
- select only needed agents (not everyone by default).
- keep selected_agents order consistent with the flow graph.
''',
            ),
          ],
        ),
      );

      final _OrchestrationPlan? parsed = _parseOrchestrationPlan(
        rawText: response.text,
        session: session,
        candidates: candidates,
        latestUserRequest: latestUserRequest,
      );
      return _normalizeOrchestrationPlan(
        session: session,
        candidates: candidates,
        plan: parsed ?? fallback,
        latestUserRequest: latestUserRequest,
      );
    } catch (_) {
      return _normalizeOrchestrationPlan(
        session: session,
        candidates: candidates,
        plan: fallback,
        latestUserRequest: latestUserRequest,
      );
    }
  }

  _OrchestrationPlan? _parseOrchestrationPlan({
    required String rawText,
    required _MockSession session,
    required List<_SessionAgent> candidates,
    required String latestUserRequest,
  }) {
    final String payload = _extractJsonPayload(rawText);
    if (payload.isEmpty) return null;
    dynamic decoded;
    try {
      decoded = jsonDecode(payload);
    } catch (_) {
      return null;
    }
    if (decoded is! Map<dynamic, dynamic>) return null;

    final Map<String, _SessionAgent> candidatesById = <String, _SessionAgent>{
      for (final _SessionAgent item in candidates) item.id: item,
    };
    final Set<String> validIds = candidatesById.keys.toSet();

    final String intentRaw = decoded['intent']?.toString().trim() ?? '';
    final String chainRaw = decoded['chain']?.toString().trim() ?? '';
    String mode =
        decoded['execution_mode']?.toString().trim().toLowerCase() ?? '';

    final Map<String, String> taskHints = <String, String>{};
    final Map<String, List<String>> dependsOn = <String, List<String>>{};
    final List<String> selectedIds = <String>[];
    final Set<String> selectedSet = <String>{};

    final dynamic selectedRaw = decoded['selected_agents'];
    if (selectedRaw is List<dynamic>) {
      for (final dynamic entry in selectedRaw) {
        String id = '';
        String task = '';
        if (entry is Map<dynamic, dynamic>) {
          id = entry['agent_id']?.toString().trim() ?? '';
          task = entry['task']?.toString().trim() ?? '';
        } else if (entry is String) {
          id = entry.trim();
        }
        if (id.isEmpty || !validIds.contains(id)) continue;
        if (selectedSet.add(id)) {
          selectedIds.add(id);
        }
        if (task.isNotEmpty) {
          taskHints[id] = task;
        }
        final dynamic dependsRaw =
            entry is Map<dynamic, dynamic> ? entry['depends_on'] : null;
        if (dependsRaw is List<dynamic>) {
          final List<String> depends = dependsRaw
              .map((dynamic item) => item?.toString().trim() ?? '')
              .where((String item) => item.isNotEmpty && item != id)
              .toList(growable: false);
          if (depends.isNotEmpty) {
            dependsOn[id] = depends;
          }
        }
      }
    }

    if (selectedIds.isEmpty) {
      final dynamic altIds = decoded['selected_agent_ids'];
      if (altIds is List<dynamic>) {
        for (final dynamic entry in altIds) {
          final String id = entry?.toString().trim() ?? '';
          if (id.isEmpty || !validIds.contains(id)) continue;
          if (selectedSet.add(id)) {
            selectedIds.add(id);
          }
        }
      }
    }

    if (selectedIds.isEmpty) return null;

    if (mode != 'single' && mode != 'sequential' && mode != 'parallel') {
      mode = _resolveExecutionModeForSelection(
        session: session,
        selectedAgentIds: selectedIds,
      );
    }

    final String intent = intentRaw.isEmpty
        ? 'Goal: ${_clipForChain(latestUserRequest)}'
        : intentRaw;
    final String chain = chainRaw.isEmpty
        ? 'Agents selected according to configured flow and role responsibilities.'
        : chainRaw;

    return _OrchestrationPlan(
      intent: intent,
      chain: chain,
      executionMode: mode,
      selectedAgentIds: selectedIds,
      taskHints: taskHints,
      dependsOn: dependsOn,
    );
  }
}
