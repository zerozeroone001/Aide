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
  });

  final AiProviderConfig config;
  final String? apiKeyOverride;
  final String model;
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
      final _AgentRuntimeConfig runtime =
          await _resolveAgentRuntimeConfig(orchestrator);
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

  _OrchestrationPlan _normalizeOrchestrationPlan({
    required _MockSession session,
    required List<_SessionAgent> candidates,
    required _OrchestrationPlan plan,
    required String latestUserRequest,
  }) {
    if (candidates.isEmpty) {
      return plan;
    }

    final Map<String, _SessionAgent> candidatesById = <String, _SessionAgent>{
      for (final _SessionAgent item in candidates) item.id: item,
    };
    final List<String> orderedIds = _orderedCandidateIdsByFlow(
      session: session,
      candidates: candidates,
    );
    if (orderedIds.isEmpty) {
      return plan;
    }
    final Set<String> orderedSet = orderedIds.toSet();
    final List<String> parsedOrdered = _dedupeOrdered(
      plan.selectedAgentIds.where((String id) => orderedSet.contains(id)),
    );
    final Set<String> reachableFromUser = _reachableFromUser(
      links: session.flowLinks,
      validAgentIds: orderedSet,
    );
    final bool hasUserEntryLink = session.flowLinks.any(
      (_FlowLinkDraft link) =>
          link.fromId == 'user' && orderedSet.contains(link.toId),
    );

    final Set<String> selectedSet = parsedOrdered.toSet();
    if (selectedSet.isEmpty) {
      final Set<String> mentioned = _collectMentionedAgentIds(
        request: latestUserRequest,
        candidates: candidates,
      );
      selectedSet.addAll(mentioned.where(orderedSet.contains));
    }
    if (selectedSet.isNotEmpty && session.flowLinks.isNotEmpty) {
      final Set<String> expanded = _expandWithFlowDependencies(
        session: session,
        candidateIds: orderedSet,
        seedAgentIds: selectedSet,
      );
      selectedSet
        ..clear()
        ..addAll(expanded);
    }

    if (hasUserEntryLink && reachableFromUser.isNotEmpty) {
      selectedSet.removeWhere((String id) => !reachableFromUser.contains(id));
      if (selectedSet.isEmpty) {
        selectedSet.addAll(
          orderedIds.where((String id) => reachableFromUser.contains(id)),
        );
      }
    }

    if (selectedSet.isEmpty) {
      selectedSet.add(orderedIds.first);
    }
    final bool requestForcesSequential =
        _containsSequentialDirective(latestUserRequest);
    final bool planForcesSequential =
        plan.executionMode == 'sequential' || plan.dependsOn.isNotEmpty;
    final bool preferParsedOrder =
        requestForcesSequential || planForcesSequential;
    final List<String> flowOrdered =
        orderedIds.where(selectedSet.contains).toList(growable: false);
    List<String> selectedOrdered = preferParsedOrder && parsedOrdered.isNotEmpty
        ? <String>[
            ...parsedOrdered.where(selectedSet.contains),
            ...flowOrdered.where((String id) => !parsedOrdered.contains(id)),
          ]
        : flowOrdered;

    final Map<String, List<String>> normalizedDependsOn =
        _normalizeDependsOnMap(
      selectedAgentIds: selectedOrdered,
      dependsOn: plan.dependsOn,
    );
    if (normalizedDependsOn.isNotEmpty) {
      selectedOrdered = _topologicalOrderByDependsOn(
        selectedAgentIds: selectedOrdered,
        dependsOn: normalizedDependsOn,
      );
    }

    final String mode;
    if (selectedOrdered.length <= 1) {
      mode = 'single';
    } else if (requestForcesSequential ||
        planForcesSequential ||
        normalizedDependsOn.isNotEmpty) {
      mode = 'sequential';
    } else {
      mode = _resolveExecutionModeForSelection(
        session: session,
        selectedAgentIds: selectedOrdered,
      );
    }

    final Map<String, String> taskHints = <String, String>{};
    for (int i = 0; i < selectedOrdered.length; i++) {
      final String id = selectedOrdered[i];
      final String existing = plan.taskHints[id]?.trim() ?? '';
      if (existing.isNotEmpty) {
        taskHints[id] = existing;
        continue;
      }
      final _SessionAgent agent = candidatesById[id]!;
      taskHints[id] = _buildDefaultTaskHint(
        agent: agent,
        mode: mode,
        index: i,
        total: selectedOrdered.length,
      );
    }

    final String intent = plan.intent.trim().isEmpty
        ? 'Goal: ${_clipForChain(latestUserRequest)}'
        : plan.intent.trim();
    final String chain = _buildOrchestratorChainSummary(
      session: session,
      candidatesById: candidatesById,
      selectedAgentIds: selectedOrdered,
      executionMode: mode,
      fallbackChain: plan.chain,
    );

    return _OrchestrationPlan(
      intent: intent,
      chain: chain,
      executionMode: mode,
      selectedAgentIds: selectedOrdered,
      taskHints: taskHints,
      dependsOn: normalizedDependsOn,
    );
  }

  List<String> _dedupeOrdered(Iterable<String> source) {
    final List<String> result = <String>[];
    final Set<String> seen = <String>{};
    for (final String id in source) {
      if (seen.add(id)) {
        result.add(id);
      }
    }
    return result;
  }

  bool _containsSequentialDirective(String request) {
    final String text = request.toLowerCase();
    const List<String> hints = <String>[
      '先',
      '然后',
      '再让',
      '再由',
      '之后',
      '依次',
      '顺序',
      '先让',
      '最后',
      'first',
      'then',
      'after',
      'next',
      'in order',
      'sequential',
    ];
    return hints.any((String hint) => text.contains(hint));
  }

  Map<String, List<String>> _normalizeDependsOnMap({
    required List<String> selectedAgentIds,
    required Map<String, List<String>> dependsOn,
  }) {
    if (dependsOn.isEmpty || selectedAgentIds.isEmpty) {
      return const <String, List<String>>{};
    }
    final Set<String> selected = selectedAgentIds.toSet();
    final Map<String, List<String>> result = <String, List<String>>{};
    for (final MapEntry<String, List<String>> entry in dependsOn.entries) {
      if (!selected.contains(entry.key)) continue;
      final List<String> deps = _dedupeOrdered(
        entry.value.where(
          (String id) => id != entry.key && selected.contains(id),
        ),
      );
      if (deps.isNotEmpty) {
        result[entry.key] = deps;
      }
    }
    return result;
  }

  List<String> _topologicalOrderByDependsOn({
    required List<String> selectedAgentIds,
    required Map<String, List<String>> dependsOn,
  }) {
    if (selectedAgentIds.length <= 1 || dependsOn.isEmpty) {
      return selectedAgentIds;
    }
    final Map<String, int> order = <String, int>{
      for (int i = 0; i < selectedAgentIds.length; i++) selectedAgentIds[i]: i,
    };
    final Map<String, int> indegree = <String, int>{
      for (final String id in selectedAgentIds) id: 0,
    };
    final Map<String, List<String>> graph = <String, List<String>>{
      for (final String id in selectedAgentIds) id: <String>[],
    };
    dependsOn.forEach((String id, List<String> deps) {
      for (final String dep in deps) {
        graph[dep]!.add(id);
        indegree[id] = (indegree[id] ?? 0) + 1;
      }
    });

    final List<String> queue = indegree.entries
        .where((MapEntry<String, int> item) => item.value == 0)
        .map((MapEntry<String, int> item) => item.key)
        .toList(growable: true)
      ..sort((String a, String b) => (order[a] ?? 0).compareTo(order[b] ?? 0));
    final List<String> output = <String>[];
    while (queue.isNotEmpty) {
      final String current = queue.removeAt(0);
      output.add(current);
      for (final String next in graph[current]!) {
        final int value = (indegree[next] ?? 0) - 1;
        indegree[next] = value;
        if (value == 0) {
          queue.add(next);
        }
      }
      queue.sort(
          (String a, String b) => (order[a] ?? 0).compareTo(order[b] ?? 0));
    }
    if (output.length != selectedAgentIds.length) {
      return selectedAgentIds;
    }
    return output;
  }

  List<String> _orderedCandidateIdsByFlow({
    required _MockSession session,
    required List<_SessionAgent> candidates,
  }) {
    final List<_SessionAgent> orderedAgents = _pickReplyAgents(session);
    if (orderedAgents.isEmpty) {
      return candidates
          .map((_SessionAgent item) => item.id)
          .toList(growable: false);
    }
    return orderedAgents
        .map((_SessionAgent item) => item.id)
        .toList(growable: false);
  }

  String _buildDefaultTaskHint({
    required _SessionAgent agent,
    required String mode,
    required int index,
    required int total,
  }) {
    final String role =
        agent.role.trim().isEmpty ? 'assistant' : agent.role.trim();
    final String modeHint;
    if (mode == 'parallel') {
      modeHint = 'Work independently and do not assume other agent outputs.';
    } else if (index == 0) {
      modeHint = 'Produce a clear output for downstream agents.';
    } else {
      modeHint = 'Use upstream outputs and continue only your own scope.';
    }
    return '${agent.name} ($role) handles only the role-matching part. $modeHint';
  }

  String _buildOrchestratorChainSummary({
    required _MockSession session,
    required Map<String, _SessionAgent> candidatesById,
    required List<String> selectedAgentIds,
    required String executionMode,
    required String fallbackChain,
  }) {
    if (selectedAgentIds.isEmpty) {
      return fallbackChain.trim().isEmpty
          ? 'No execution agent selected.'
          : fallbackChain.trim();
    }
    final Set<String> selectedSet = selectedAgentIds.toSet();
    final List<String> selectedNames = selectedAgentIds
        .map((String id) => candidatesById[id]?.name ?? id)
        .toList(growable: false);

    final List<String> flowEdges = <String>[];
    for (final _FlowLinkDraft link in session.flowLinks) {
      if (!selectedSet.contains(link.toId)) continue;
      if (link.fromId != 'user' && !selectedSet.contains(link.fromId)) continue;
      final String fromName = link.fromId == 'user'
          ? 'user'
          : (candidatesById[link.fromId]?.name ?? link.fromId);
      final String toName = candidatesById[link.toId]?.name ?? link.toId;
      flowEdges.add('$fromName -> $toName');
    }

    final String namesText = selectedNames.join(' -> ');
    if (flowEdges.isEmpty) {
      return 'Flow-aligned dispatch (mode=$executionMode). Selected: $namesText.';
    }
    return 'Flow-aligned dispatch (mode=$executionMode): ${flowEdges.join(' ; ')}. Selected: $namesText.';
  }

  _OrchestrationPlan _buildFallbackOrchestrationPlan({
    required _MockSession session,
    required List<_SessionAgent> candidates,
    required String latestUserRequest,
  }) {
    if (candidates.isEmpty) {
      return const _OrchestrationPlan(
        intent: 'No executable agent is available.',
        chain: 'Add execution agents first.',
        executionMode: 'single',
        selectedAgentIds: <String>[],
        taskHints: <String, String>{},
        dependsOn: <String, List<String>>{},
      );
    }

    final List<String> orderedIds =
        candidates.map((_SessionAgent item) => item.id).toList(growable: false);
    final Set<String> mentioned = _collectMentionedAgentIds(
      request: latestUserRequest,
      candidates: candidates,
    );
    List<String> selectedIds;
    if (mentioned.isNotEmpty) {
      final Set<String> expanded = _expandWithFlowDependencies(
        session: session,
        candidateIds: orderedIds.toSet(),
        seedAgentIds: mentioned,
      );
      selectedIds = orderedIds
          .where((String id) => expanded.contains(id))
          .toList(growable: false);
    } else {
      selectedIds = orderedIds;
    }
    if (selectedIds.isEmpty) {
      selectedIds = orderedIds;
    }

    final String mode = _resolveExecutionModeForSelection(
      session: session,
      selectedAgentIds: selectedIds,
    );
    final Map<String, String> taskHints = <String, String>{};
    final Map<String, List<String>> dependsOn = <String, List<String>>{};
    for (int i = 0; i < selectedIds.length; i++) {
      final _SessionAgent agent = candidates.firstWhere(
        (_SessionAgent item) => item.id == selectedIds[i],
      );
      final String role =
          agent.role.trim().isEmpty ? 'assistant' : agent.role.trim();
      final String suffix =
          mode == 'sequential' && i > 0 ? ' Use upstream outputs.' : '';
      taskHints[agent.id] =
          '${agent.name} ($role) handles a role-matching part of the request.$suffix';
      if (mode == 'sequential' && i > 0) {
        dependsOn[agent.id] = <String>[selectedIds[i - 1]];
      }
    }

    return _OrchestrationPlan(
      intent: 'Goal: ${_clipForChain(latestUserRequest)}',
      chain:
          'Selection is based on user assignment (if any), then configured flow, then role match.',
      executionMode: mode,
      selectedAgentIds: selectedIds,
      taskHints: taskHints,
      dependsOn: dependsOn,
    );
  }

  Set<String> _collectMentionedAgentIds({
    required String request,
    required List<_SessionAgent> candidates,
  }) {
    final String lower = request.toLowerCase();
    final Set<String> result = <String>{};
    for (final _SessionAgent agent in candidates) {
      final String id = agent.id.trim().toLowerCase();
      final String name = agent.name.trim().toLowerCase();
      if (id.isNotEmpty && lower.contains(id)) {
        result.add(agent.id);
        continue;
      }
      if (name.isNotEmpty && lower.contains(name)) {
        result.add(agent.id);
      }
    }
    return result;
  }

  Set<String> _expandWithFlowDependencies({
    required _MockSession session,
    required Set<String> candidateIds,
    required Set<String> seedAgentIds,
  }) {
    final Map<String, Set<String>> reverseGraph = <String, Set<String>>{};
    for (final _FlowLinkDraft link in session.flowLinks) {
      if (!candidateIds.contains(link.fromId) ||
          !candidateIds.contains(link.toId)) {
        continue;
      }
      reverseGraph.putIfAbsent(link.toId, () => <String>{}).add(link.fromId);
    }

    final Set<String> result = <String>{...seedAgentIds};
    final List<String> queue = <String>[...seedAgentIds];
    while (queue.isNotEmpty) {
      final String current = queue.removeAt(0);
      final Set<String> upstream = reverseGraph[current] ?? const <String>{};
      for (final String item in upstream) {
        if (result.add(item)) {
          queue.add(item);
        }
      }
    }
    return result;
  }

  String _resolveExecutionModeForSelection({
    required _MockSession session,
    required List<String> selectedAgentIds,
  }) {
    if (selectedAgentIds.length <= 1) return 'single';
    final Set<String> selected = selectedAgentIds.toSet();
    final Map<String, int> indegree = <String, int>{
      for (final String id in selected) id: 0,
    };
    final Map<String, int> outdegree = <String, int>{
      for (final String id in selected) id: 0,
    };
    for (final _FlowLinkDraft link in session.flowLinks) {
      if (!selected.contains(link.fromId) || !selected.contains(link.toId)) {
        continue;
      }
      indegree[link.toId] = (indegree[link.toId] ?? 0) + 1;
      outdegree[link.fromId] = (outdegree[link.fromId] ?? 0) + 1;
    }
    final int startCount =
        indegree.values.where((int value) => value == 0).length;
    final bool hasBranch = outdegree.values.any((int value) => value > 1);
    if (startCount > 1 || hasBranch) {
      return 'parallel';
    }
    return 'sequential';
  }

  String _buildFlowDescription({
    required _MockSession session,
    required Map<String, _SessionAgent> candidatesById,
  }) {
    if (session.flowLinks.isEmpty) {
      return 'No explicit flow links.';
    }
    final List<String> lines = <String>[];
    for (final _FlowLinkDraft link in session.flowLinks) {
      final String fromName = link.fromId == 'user'
          ? 'user'
          : (candidatesById[link.fromId]?.name ?? '');
      final String toName = link.toId == 'user'
          ? 'user'
          : (candidatesById[link.toId]?.name ?? '');
      if (fromName.isEmpty || toName.isEmpty) continue;
      lines.add('$fromName -> $toName');
    }
    if (lines.isEmpty) {
      return 'No usable links among current execution agents.';
    }
    return lines.map((String item) => '- $item').join('\n');
  }

  String _extractJsonPayload(String rawText) {
    final String text = rawText.trim();
    if (text.isEmpty) return '';
    final RegExp fenced =
        RegExp(r'```(?:json)?\s*([\s\S]*?)\s*```', multiLine: true);
    final Match? match = fenced.firstMatch(text);
    if (match != null) {
      return match.group(1)?.trim() ?? '';
    }

    final int start = text.indexOf('{');
    final int end = text.lastIndexOf('}');
    if (start >= 0 && end > start) {
      return text.substring(start, end + 1).trim();
    }
    return text;
  }

  void _markChatMessageStreaming({
    required String messageId,
    required int streamNonce,
  }) {
    if (!mounted || streamNonce != _chatStreamNonce) return;
    setState(() {
      _chatStreamingMessageId = messageId;
      _chatStreamingMessageIds.add(messageId);
    });
  }

  void _unmarkChatMessageStreaming({
    required String messageId,
    required int streamNonce,
  }) {
    if (!mounted || streamNonce != _chatStreamNonce) return;
    setState(() {
      _chatStreamingMessageIds.remove(messageId);
      if (_chatStreamingMessageId == messageId) {
        _chatStreamingMessageId = _chatStreamingMessageIds.isEmpty
            ? ''
            : _chatStreamingMessageIds.first;
      }
    });
  }

  void _updateMessageContent({
    required String sessionId,
    required String messageId,
    required String content,
    int? tokenUsage,
  }) {
    if (!mounted) return;
    setState(() {
      final int sessionIndex =
          _sessionItems.indexWhere((_MockSession s) => s.id == sessionId);
      if (sessionIndex < 0) return;
      final _MockSession target = _sessionItems[sessionIndex];
      final List<_SessionMessage> updated = target.messages
          .map(
            (_SessionMessage msg) => msg.id == messageId
                ? _SessionMessage(
                    id: msg.id,
                    role: msg.role,
                    agentId: msg.agentId,
                    content: content,
                    time: msg.time,
                    tokenUsage: tokenUsage ?? msg.tokenUsage,
                    createdAt: msg.createdAt,
                  )
                : msg,
          )
          .toList(growable: false);
      _sessionItems[sessionIndex] = target.copyWith(messages: updated);
    });
  }

  List<_SessionMessage> _replaceMessageInList({
    required List<_SessionMessage> messages,
    required String messageId,
    required String content,
    required int tokenUsage,
  }) {
    return messages
        .map(
          (_SessionMessage msg) => msg.id == messageId
              ? _SessionMessage(
                  id: msg.id,
                  role: msg.role,
                  agentId: msg.agentId,
                  content: content,
                  time: msg.time,
                  tokenUsage: tokenUsage,
                  createdAt: msg.createdAt,
                  imageAttachments: msg.imageAttachments,
                )
              : msg,
        )
        .toList(growable: false);
  }

  Future<_AgentRuntimeConfig> _resolveAgentRuntimeConfig(
    _SessionAgent agent,
  ) async {
    final _ModelChannel? channel = _resolveAgentChannel(agent);
    final String? channelApiKey =
        channel == null ? null : await _readModelChannelApiKey(channel.id);
    if (channel != null &&
        (channelApiKey == null || channelApiKey.trim().isEmpty)) {
      throw StateError('API key is missing for channel: ${channel.name}');
    }

    final String agentModel = agent.model.trim();
    final String fallbackModel = _currentAiConfig.model.trim();
    final String model = agentModel.isNotEmpty
        ? agentModel
        : (fallbackModel.isEmpty ? 'assistant' : fallbackModel);

    final AiProviderConfig config = channel == null
        ? _currentAiConfig.copyWith(model: model)
        : AiProviderConfig(
            type: _providerTypeForChannelType(channel.type),
            baseUrl: channel.apiBaseUrl,
            model: model,
            enabled: true,
          );

    return _AgentRuntimeConfig(
      config: config,
      apiKeyOverride: channelApiKey,
      model: model,
    );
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
      final _AgentRuntimeConfig runtime =
          await _resolveAgentRuntimeConfig(agent);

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
