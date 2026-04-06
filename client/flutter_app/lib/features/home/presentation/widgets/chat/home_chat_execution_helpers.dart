part of '../../../home_page.dart';

extension _HomeChatExecutionHelpers on _HomePageState {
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

  Future<List<_AgentRuntimeConfig>> _resolveAgentRuntimeConfigs(
    _SessionAgent agent,
  ) async {
    final String preferredChannelId = agent.provider.trim();
    final String agentModel = agent.model.trim();
    final String fallbackModel = _currentAiConfig.model.trim();
    final String model = agentModel.isNotEmpty
        ? agentModel
        : (fallbackModel.isEmpty ? 'assistant' : fallbackModel);
    final List<_AgentRuntimeConfig> runtimes = <_AgentRuntimeConfig>[];

    final List<_ModelRouteCandidate> routed = await _buildModelRouteCandidates(
      channels: _modelChannels,
      model: model,
      readApiKey: _readModelChannelApiKey,
      preferredChannelId: preferredChannelId,
    );
    for (final _ModelRouteCandidate candidate in routed) {
      runtimes.add(
        _AgentRuntimeConfig(
          config: AiProviderConfig(
            type: _providerTypeForChannelType(candidate.channel.type),
            baseUrl: candidate.channel.apiBaseUrl,
            model: model,
            enabled: true,
          ),
          apiKeyOverride: candidate.apiKey,
          model: model,
          channelId: candidate.channel.id,
        ),
      );
    }
    if (runtimes.isNotEmpty) {
      return runtimes;
    }

    final _ModelChannel? channel = _resolveAgentChannel(agent);
    final String? channelApiKey =
        channel == null ? null : await _readModelChannelApiKey(channel.id);
    if (channel != null &&
        (channelApiKey == null || channelApiKey.trim().isEmpty)) {
      throw StateError('API key is missing for channel: ${channel.name}');
    }

    final AiProviderConfig config = channel == null
        ? _currentAiConfig.copyWith(model: model)
        : AiProviderConfig(
            type: _providerTypeForChannelType(channel.type),
            baseUrl: channel.apiBaseUrl,
            model: model,
            enabled: true,
          );

    runtimes.add(
      _AgentRuntimeConfig(
        config: config,
        apiKeyOverride: channelApiKey,
        model: model,
        channelId: channel?.id ?? '',
      ),
    );
    return runtimes;
  }
}
