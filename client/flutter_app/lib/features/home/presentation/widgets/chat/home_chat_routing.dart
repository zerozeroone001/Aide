part of '../../../home_page.dart';

extension _HomeChatRouting on _HomePageState {
  _SessionAgent _resolveOrchestratorAgent(_MockSession session) {
    final List<_SessionAgent> agents = session.agents;
    final String orchestratorId = session.orchestratorAgentId.trim();
    if (agents.isEmpty) {
      return const _SessionAgent(
        id: 'assistant',
        name: 'Assistant',
        role: 'orchestrator',
        model: 'assistant',
        avatar: 'A',
      );
    }
    if (orchestratorId.isNotEmpty) {
      for (final _SessionAgent agent in agents) {
        if (agent.id == orchestratorId) {
          return agent;
        }
      }
    }
    return const _SessionAgent(
      id: 'orchestrator_virtual',
      name: 'Main Agent',
      role: 'orchestrator',
      model: 'assistant',
      avatar: 'M',
    );
  }

  bool _sessionHasOrchestrator(_MockSession session) {
    final String orchestratorId = session.orchestratorAgentId.trim();
    if (orchestratorId.isEmpty) return false;
    for (final _SessionAgent agent in session.agents) {
      if (agent.id == orchestratorId) {
        return true;
      }
    }
    return false;
  }

  List<_SessionAgent> _executionAgents(_MockSession session) {
    final List<_SessionAgent> agents = session.agents;
    if (agents.isEmpty) return const <_SessionAgent>[];
    if (!_sessionHasOrchestrator(session)) {
      return List<_SessionAgent>.from(agents);
    }
    final String orchestratorId = _resolveOrchestratorAgent(session).id;
    return agents
        .where((_SessionAgent item) => item.id != orchestratorId)
        .toList(growable: false);
  }

  _SessionAgent _pickReplyAgent(_MockSession session) {
    final List<_SessionAgent> chain = _pickReplyAgents(session);
    if (chain.isNotEmpty) {
      return chain.first;
    }
    return const _SessionAgent(
      id: 'assistant',
      name: 'Assistant',
      role: 'assistant',
      model: 'assistant',
      avatar: 'A',
    );
  }

  List<_SessionAgent> _pickReplyAgents(_MockSession session) {
    final List<_SessionAgent> agents = _executionAgents(session);
    if (agents.isEmpty) {
      return const <_SessionAgent>[];
    }

    if (session.flowLinks.isEmpty) {
      final List<_SessionAgent> assistantFirst = <_SessionAgent>[
        ...agents.where((a) => a.role.toLowerCase().contains('assistant')),
        ...agents.where((a) => !a.role.toLowerCase().contains('assistant')),
      ];
      return assistantFirst;
    }

    final Map<String, _SessionAgent> byId = <String, _SessionAgent>{
      for (final _SessionAgent agent in agents) agent.id: agent,
    };
    final Set<String> reachableFromUser = _reachableFromUser(
      links: session.flowLinks,
      validAgentIds: byId.keys.toSet(),
    );
    final Map<String, int> indegree = <String, int>{
      for (final _SessionAgent agent in agents) agent.id: 0,
    };
    final Map<String, List<String>> graph = <String, List<String>>{
      for (final _SessionAgent agent in agents) agent.id: <String>[],
    };

    for (final _FlowLinkDraft link in session.flowLinks) {
      if (!byId.containsKey(link.fromId) || !byId.containsKey(link.toId)) {
        continue;
      }
      graph[link.fromId]!.add(link.toId);
      indegree[link.toId] = (indegree[link.toId] ?? 0) + 1;
    }

    final Map<String, int> order = <String, int>{
      for (int i = 0; i < agents.length; i++) agents[i].id: i,
    };

    final List<String> queue = indegree.entries
        .where((entry) => entry.value == 0)
        .map((entry) => entry.key)
        .toList(growable: true)
      ..sort((a, b) => (order[a] ?? 0).compareTo(order[b] ?? 0));

    final List<_SessionAgent> result = <_SessionAgent>[];
    while (queue.isNotEmpty) {
      final String id = queue.removeAt(0);
      final _SessionAgent? current = byId[id];
      if (current == null) continue;
      result.add(current);
      for (final String next in graph[id]!) {
        final int value = (indegree[next] ?? 0) - 1;
        indegree[next] = value;
        if (value == 0) {
          queue.add(next);
        }
      }
      queue.sort((a, b) => (order[a] ?? 0).compareTo(order[b] ?? 0));
    }

    if (result.length == agents.length) {
      return _orderWithUserReachability(result, reachableFromUser);
    }

    final Set<String> appended = result.map((a) => a.id).toSet();
    final List<_SessionAgent> fallback = <_SessionAgent>[...result];
    for (final _SessionAgent agent in agents) {
      if (appended.add(agent.id)) {
        fallback.add(agent);
      }
    }
    return _orderWithUserReachability(fallback, reachableFromUser);
  }

  Set<String> _reachableFromUser({
    required List<_FlowLinkDraft> links,
    required Set<String> validAgentIds,
  }) {
    final Map<String, List<String>> graph = <String, List<String>>{};
    for (final _FlowLinkDraft link in links) {
      graph.putIfAbsent(link.fromId, () => <String>[]).add(link.toId);
    }
    final List<String> queue = <String>['user'];
    final Set<String> visited = <String>{'user'};
    final Set<String> reachableAgents = <String>{};

    while (queue.isNotEmpty) {
      final String current = queue.removeAt(0);
      final List<String> next = graph[current] ?? const <String>[];
      for (final String target in next) {
        if (visited.add(target)) {
          queue.add(target);
        }
        if (validAgentIds.contains(target)) {
          reachableAgents.add(target);
        }
      }
    }
    return reachableAgents;
  }

  List<_SessionAgent> _orderWithUserReachability(
    List<_SessionAgent> source,
    Set<String> reachableFromUser,
  ) {
    if (reachableFromUser.isEmpty) return source;
    final List<_SessionAgent> prioritized = <_SessionAgent>[];
    final List<_SessionAgent> rest = <_SessionAgent>[];
    for (final _SessionAgent item in source) {
      if (reachableFromUser.contains(item.id)) {
        prioritized.add(item);
      } else {
        rest.add(item);
      }
    }
    return <_SessionAgent>[...prioritized, ...rest];
  }

  _ModelChannel? _resolveAgentChannel(_SessionAgent assistantAgent) {
    if (_modelChannels.isEmpty) return null;

    final String provider = assistantAgent.provider.trim();
    if (provider.isNotEmpty) {
      final String normalized = provider.toLowerCase();
      for (final _ModelChannel channel in _modelChannels) {
        if (channel.id.toLowerCase() == normalized ||
            channel.name.trim().toLowerCase() == normalized ||
            channel.type.label.toLowerCase() == normalized) {
          return channel;
        }
      }

      for (final _ModelChannel channel in _modelChannels) {
        final String channelName = channel.name.trim().toLowerCase();
        final String typeLabel = channel.type.label.toLowerCase();
        if (channelName.contains(normalized) ||
            typeLabel.contains(normalized) ||
            normalized.contains(channelName) ||
            normalized.contains(typeLabel)) {
          return channel;
        }
      }
    }

    final String model = assistantAgent.model.trim();
    if (model.isNotEmpty) {
      final List<_ModelChannel> matchedChannels = _modelChannels
          .where(
            (_ModelChannel channel) => channel.models.any(
              (_ModelChannelModel item) => item.name.trim() == model,
            ),
          )
          .toList(growable: false);
      if (matchedChannels.length == 1) {
        return matchedChannels.first;
      }
      if (matchedChannels.isNotEmpty) {
        final _ModelChannel? preferred = _currentAiDrivenChannel();
        if (preferred != null) {
          for (final _ModelChannel channel in matchedChannels) {
            if (channel.id == preferred.id) {
              return channel;
            }
          }
        }
      }
    }

    final _ModelChannel? preferred = _currentAiDrivenChannel();
    if (preferred == null) return null;
    if (model.isEmpty ||
        preferred.models.any(
          (_ModelChannelModel item) => item.name.trim() == model,
        )) {
      return preferred;
    }
    return null;
  }

  _ModelChannel? _currentAiDrivenChannel() {
    final List<_AiDrivenModelOption> options = _aiDrivenModelOptions();
    if (options.isEmpty) return null;
    final String? currentKey = _currentAiDrivenModelKey(options);
    if (currentKey == null) return null;
    final _AiDrivenModelOption? selected =
        options.cast<_AiDrivenModelOption?>().firstWhere(
              (_AiDrivenModelOption? item) =>
                  item != null && item.key == currentKey,
              orElse: () => null,
            );
    if (selected == null) return null;
    for (final _ModelChannel channel in _modelChannels) {
      if (channel.id == selected.channelId) {
        return channel;
      }
    }
    return null;
  }

  AiProviderType _providerTypeForChannelType(_ModelChannelType type) {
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
}
