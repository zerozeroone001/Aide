part of '../../../home_page.dart';

extension _HomeConversationSection on _HomePageState {
  Future<void> _showEditConversationDialog(
      HomeThemeStyle theme, int index) async {
    if (index < 0 || index >= _sessionItems.length) return;
    final _MockSession session = _sessionItems[index];
    final String initialOrchestratorDraftId = session.agents.any(
      (_SessionAgent item) => item.id == session.orchestratorAgentId,
    )
        ? session.orchestratorAgentId
        : '';
    final _NewSessionDraft initialDraft = _NewSessionDraft(
      title: session.title,
      conversationStyle: session.conversationStyle,
      agents: session.agents
          .map(
            (_SessionAgent a) => _NewAgentDraft(
              draftId: a.id,
              name: a.name,
              avatar: a.avatar,
              avatarImageBytes: a.avatarImageBytes,
              provider: _normalizeProvider(a.provider),
              model: a.model,
              duty: a.role,
              prompt: _stripBoundSkillsFromPrompt(a.prompt),
              skillNames: List<String>.from(a.skillNames),
            ),
          )
          .toList(growable: false),
      orchestratorAgentDraftId: initialOrchestratorDraftId,
      flowLinks: session.flowLinks
          .map((_FlowLinkDraft e) => e.copy())
          .toList(growable: false),
      flowPositions: Map<String, Offset>.from(session.flowPositions),
    );

    final _NewSessionDraft? draft = await _showConversationConfigDialog(
      theme: theme,
      dialogTitle: '\u7f16\u8f91\u4f1a\u8bdd',
      confirmText: '\u4fdd\u5b58\u4f1a\u8bdd',
      initialDraft: initialDraft,
    );
    if (!mounted || draft == null) return;

    final int ts = DateTime.now().millisecondsSinceEpoch;
    final Map<String, _SessionAgent> oldById = <String, _SessionAgent>{
      for (final _SessionAgent a in session.agents) a.id: a
    };
    final Map<String, String> idByDraftId = <String, String>{'user': 'user'};

    final List<_SessionAgent> agents =
        draft.agents.asMap().entries.map((MapEntry<int, _NewAgentDraft> e) {
      final String id = oldById.containsKey(e.value.draftId)
          ? e.value.draftId
          : 'agent_custom_${ts}_${e.key}';
      idByDraftId[e.value.draftId] = id;
      return _SessionAgent(
        id: id,
        name: e.value.name.trim(),
        role: e.value.duty.trim().isEmpty ? 'assistant' : e.value.duty.trim(),
        model: e.value.model,
        avatar: e.value.avatar.trim().isEmpty
            ? 'A'
            : e.value.avatar.trim().substring(0, 1).toUpperCase(),
        avatarImageBytes: e.value.avatarImageBytes,
        provider: e.value.provider,
        prompt: _composeAgentPromptWithSkills(
          basePrompt: e.value.prompt.trim(),
          skillNames: e.value.skillNames,
        ),
        skillNames: List<String>.from(e.value.skillNames),
      );
    }).toList(growable: false);
    final String orchestratorAgentId =
        idByDraftId[draft.orchestratorAgentDraftId] ?? '';

    final List<_FlowLinkDraft> links = draft.flowLinks
        .map((_FlowLinkDraft l) => _FlowLinkDraft(
            fromId: idByDraftId[l.fromId] ?? l.fromId,
            toId: idByDraftId[l.toId] ?? l.toId))
        .where((_FlowLinkDraft l) => l.fromId != l.toId)
        .toList(growable: false);

    final Map<String, Offset> positions = <String, Offset>{
      for (final MapEntry<String, Offset> e in draft.flowPositions.entries)
        (idByDraftId[e.key] ?? e.key): e.value
    };

    setState(() {
      _sessionItems[index] = session.copyWith(
        title: draft.title,
        conversationStyle: draft.conversationStyle,
        agents: agents,
        orchestratorAgentId: orchestratorAgentId,
        flowLinks: links,
        flowPositions: positions,
      );
    });
    await _persistConversationSessions();
  }

  Future<void> _showNewConversationDialog(HomeThemeStyle theme) async {
    final _ModelPickerSelection? initialSelection =
        _resolveModelPickerSelection(
      initialChannelId: '',
      initialModel: '',
    );
    final String provider = initialSelection?.channelId ?? '';
    final String model = initialSelection?.model ?? '';

    final _NewSessionDraft? draft = await _showConversationConfigDialog(
      theme: theme,
      dialogTitle: '\u65b0\u5efa\u4f1a\u8bdd',
      confirmText: '\u521b\u5efa\u4f1a\u8bdd',
      initialDraft: _NewSessionDraft(
        title: '\u65b0\u4f1a\u8bdd',
        conversationStyle: '\u591a\u52a9\u624b\u534f\u4f5c',
        agents: <_NewAgentDraft>[
          _NewAgentDraft(
            draftId: 'draft_agent_0',
            name: '\u4e3b\u63a7 Agent',
            avatar: 'M',
            avatarImageBytes: null,
            provider: provider,
            model: model,
            duty: 'orchestrator',
            prompt:
                '\u8d1f\u8d23\u610f\u56fe\u7406\u89e3\u3001\u4efb\u52a1\u62c6\u89e3\u4e0e\u6d41\u7a0b\u8c03\u5ea6\uff0c\u4e0d\u76f4\u63a5\u56de\u7b54\u7528\u6237\u5185\u5bb9\u3002',
            skillNames: <String>[],
          ),
          _NewAgentDraft(
            draftId: 'draft_agent_1',
            name: '\u6267\u884c Agent',
            avatar: 'A',
            avatarImageBytes: null,
            provider: provider,
            model: model,
            duty: 'assistant',
            prompt: '\u8bed\u6c14\uff1a\u7b80\u6d01\u3001\u4e13\u4e1a',
            skillNames: <String>[],
          ),
        ],
        orchestratorAgentDraftId: '',
        flowLinks: const <_FlowLinkDraft>[],
        flowPositions: const <String, Offset>{},
      ),
    );
    if (!mounted || draft == null) return;

    final int ts = DateTime.now().millisecondsSinceEpoch;
    final Map<String, String> idByDraftId = <String, String>{'user': 'user'};
    final List<_SessionAgent> agents =
        draft.agents.asMap().entries.map((MapEntry<int, _NewAgentDraft> e) {
      final String id = 'agent_custom_${ts}_${e.key}';
      idByDraftId[e.value.draftId] = id;
      return _SessionAgent(
        id: id,
        name: e.value.name.trim(),
        role: e.value.duty.trim().isEmpty ? 'assistant' : e.value.duty.trim(),
        model: e.value.model,
        avatar: e.value.avatar.trim().isEmpty
            ? 'A'
            : e.value.avatar.trim().substring(0, 1).toUpperCase(),
        avatarImageBytes: e.value.avatarImageBytes,
        provider: e.value.provider,
        prompt: _composeAgentPromptWithSkills(
          basePrompt: e.value.prompt.trim(),
          skillNames: e.value.skillNames,
        ),
        skillNames: List<String>.from(e.value.skillNames),
      );
    }).toList(growable: false);
    final String orchestratorAgentId =
        idByDraftId[draft.orchestratorAgentDraftId] ?? '';

    final List<_FlowLinkDraft> links = draft.flowLinks
        .map((_FlowLinkDraft l) => _FlowLinkDraft(
            fromId: idByDraftId[l.fromId] ?? l.fromId,
            toId: idByDraftId[l.toId] ?? l.toId))
        .where((_FlowLinkDraft l) => l.fromId != l.toId)
        .toList(growable: false);

    final Map<String, Offset> positions = <String, Offset>{
      for (final MapEntry<String, Offset> e in draft.flowPositions.entries)
        (idByDraftId[e.key] ?? e.key): e.value
    };

    final DateTime now = DateTime.now();
    setState(() {
      _sessionItems.add(
        _MockSession(
          id: 'sess_custom_$ts',
          title: draft.title,
          conversationStyle: draft.conversationStyle,
          agents: agents,
          orchestratorAgentId: orchestratorAgentId,
          flowLinks: links,
          flowPositions: positions,
          messages: <_SessionMessage>[
            _SessionMessage(
              id: 'msg_${ts}_welcome',
              role: 'assistant',
              agentId: agents.length > 1
                  ? agents[1].id
                  : (agents.isEmpty ? '' : agents.first.id),
              content:
                  '\u4f1a\u8bdd\u5df2\u521b\u5efa\uff0c\u4f60\u53ef\u4ee5\u76f4\u63a5\u5f00\u59cb\u8f93\u5165\u95ee\u9898\u3002',
              time:
                  '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}',
              tokenUsage: 0,
              createdAt: now.toIso8601String(),
            ),
          ],
          thoughtSteps: const <_ThoughtStep>[],
        ),
      );
      _selectedConversation = _sessionItems.length - 1;
    });
    await _persistConversationSessions();
  }

  Future<_NewSessionDraft?> _showConversationConfigDialog({
    required HomeThemeStyle theme,
    required String dialogTitle,
    required String confirmText,
    required _NewSessionDraft initialDraft,
  }) async {
    return showDialog<_NewSessionDraft>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        String sessionName = initialDraft.title;
        String conversationStyle = initialDraft.conversationStyle;
        String? errorText;
        String? agentErrorText;
        final List<_NewAgentDraft> agents = initialDraft.agents
            .map((_NewAgentDraft d) => d.copy())
            .toList(growable: true);
        String orchestratorAgentDraftId = initialDraft.orchestratorAgentDraftId;
        final List<_FlowLinkDraft> flowLinks = initialDraft.flowLinks
            .map((_FlowLinkDraft e) => e.copy())
            .toList(growable: true);
        final Map<String, Offset> flowPositions =
            Map<String, Offset>.from(initialDraft.flowPositions);
        int draftSeed = agents.length;
        int? editingAgentIndex;
        _NewAgentDraft? editingAgentDraft;
        int editorSeed = 0;

        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setDialogState) {
            return Dialog(
              backgroundColor: theme.popupBg,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: theme.panelEdge)),
              child: ConstrainedBox(
                constraints:
                    const BoxConstraints(maxWidth: 860, maxHeight: 720),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(dialogTitle,
                          style: TextStyle(
                              color: theme.textMain,
                              fontSize: 18,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 12),
                      TextFormField(
                        initialValue: sessionName,
                        onChanged: (String v) => sessionName = v,
                        style: TextStyle(color: theme.textMain),
                        decoration: _dialogInputDecoration(theme,
                            label: '\u4f1a\u8bdd\u540d\u79f0'),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        initialValue: conversationStyle,
                        onChanged: (String v) => conversationStyle = v,
                        style: TextStyle(color: theme.textMain),
                        decoration: _dialogInputDecoration(theme,
                            label: '\u4f1a\u8bdd\u98ce\u683c'),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: agents.any((_NewAgentDraft item) =>
                                item.draftId == orchestratorAgentDraftId)
                            ? orchestratorAgentDraftId
                            : '',
                        style: TextStyle(color: theme.textMain),
                        dropdownColor: theme.panelColor,
                        decoration: _dialogInputDecoration(theme,
                            label: '\u4e3b Agent'),
                        items: <DropdownMenuItem<String>>[
                          DropdownMenuItem<String>(
                            value: '',
                            child: Text(
                              '\u4e0d\u8bbe\u7f6e Agent',
                              style: TextStyle(color: theme.textMain),
                            ),
                          ),
                          ...agents.map(
                            (_NewAgentDraft agent) => DropdownMenuItem<String>(
                              value: agent.draftId,
                              child: Text(
                                agent.name.trim().isEmpty
                                    ? '\u672a\u547d\u540d Agent'
                                    : agent.name.trim(),
                                style: TextStyle(color: theme.textMain),
                              ),
                            ),
                          ),
                        ],
                        onChanged: agents.isEmpty
                            ? null
                            : (String? value) {
                                setDialogState(() {
                                  orchestratorAgentDraftId = value ?? '';
                                });
                              },
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: <Widget>[
                          Text('Agents',
                              style: TextStyle(
                                  color: theme.textMain,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600)),
                          const Spacer(),
                          OutlinedButton.icon(
                            onPressed: () {
                              final _ModelPickerSelection? initialSelection =
                                  _resolveModelPickerSelection(
                                initialChannelId: '',
                                initialModel: '',
                              );
                              final String provider =
                                  initialSelection?.channelId ?? '';
                              final String model =
                                  initialSelection?.model ?? '';
                              setDialogState(() {
                                editingAgentIndex = null;
                                editingAgentDraft = _NewAgentDraft(
                                  draftId: 'draft_agent_${draftSeed++}',
                                  name: '',
                                  avatar: 'A',
                                  avatarImageBytes: null,
                                  provider: provider,
                                  model: model,
                                  duty: '',
                                  prompt:
                                      '\u8bed\u6c14\uff1a\u7b80\u6d01\u3001\u4e13\u4e1a',
                                  skillNames: <String>[],
                                );
                                agentErrorText = null;
                                editorSeed++;
                              });
                            },
                            style: OutlinedButton.styleFrom(
                                side: BorderSide(color: theme.panelEdge),
                                foregroundColor: theme.textMain),
                            icon: const Icon(Icons.add_rounded, size: 16),
                            label: const Text('\u65b0\u589e Agent'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              LayoutBuilder(
                                builder: (BuildContext context,
                                    BoxConstraints constraints) {
                                  const double spacing = 12;
                                  final double itemWidth =
                                      (constraints.maxWidth - spacing * 2) / 3;
                                  return Wrap(
                                    spacing: spacing,
                                    runSpacing: spacing,
                                    children: <Widget>[
                                      for (int i = 0; i < agents.length; i++)
                                        SizedBox(
                                          width: itemWidth,
                                          child: _buildAgentSummaryCard(
                                            theme: theme,
                                            draft: agents[i],
                                            onEdit: () {
                                              setDialogState(() {
                                                editingAgentIndex = i;
                                                editingAgentDraft =
                                                    agents[i].copy();
                                                agentErrorText = null;
                                                editorSeed++;
                                              });
                                            },
                                            onRemove: () {
                                              setDialogState(() {
                                                final String removedId =
                                                    agents[i].draftId;
                                                agents.removeAt(i);
                                                if (orchestratorAgentDraftId ==
                                                    removedId) {
                                                  orchestratorAgentDraftId = '';
                                                }
                                                flowLinks.removeWhere(
                                                    (_FlowLinkDraft l) =>
                                                        l.fromId == removedId ||
                                                        l.toId == removedId);
                                                flowPositions.remove(removedId);
                                                if (editingAgentIndex == i) {
                                                  editingAgentIndex = null;
                                                  editingAgentDraft = null;
                                                  agentErrorText = null;
                                                } else if (editingAgentIndex !=
                                                        null &&
                                                    editingAgentIndex! > i) {
                                                  editingAgentIndex =
                                                      editingAgentIndex! - 1;
                                                }
                                              });
                                            },
                                          ),
                                        ),
                                    ],
                                  );
                                },
                              ),
                              if (editingAgentDraft != null) ...<Widget>[
                                const SizedBox(height: 8),
                                _buildAgentEditorCard(
                                  keySeed: editorSeed,
                                  theme: theme,
                                  draft: editingAgentDraft!,
                                  onPickModel: (_NewAgentDraft d) async {
                                    final _ModelPickerSelection? selection =
                                        await _showSharedModelPickerDialog(
                                      theme: theme,
                                      title: '\u9009\u62e9 Agent \u6a21\u578b',
                                      initialChannelId: d.provider,
                                      initialModel: d.model,
                                    );
                                    if (selection == null) return;
                                    setDialogState(() {
                                      d.provider = selection.channelId;
                                      d.model = selection.model;
                                    });
                                  },
                                  onPickAvatar: (_NewAgentDraft d) async {
                                    final Uint8List? avatar =
                                        await _pickSingleImage();
                                    if (avatar == null) return;
                                    setDialogState(() {
                                      d.avatarImageBytes = avatar;
                                    });
                                  },
                                  onPickSkills: (_NewAgentDraft d) async {
                                    final List<String> selected =
                                        await _showAgentSkillPickerDialog(
                                      theme: theme,
                                      current: d.skillNames,
                                    );
                                    setDialogState(() {
                                      d.skillNames = selected;
                                    });
                                  },
                                  onAvatarCleared: () {
                                    setDialogState(() {
                                      editingAgentDraft?.avatarImageBytes =
                                          null;
                                    });
                                  },
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: <Widget>[
                                    TextButton(
                                      onPressed: () {
                                        setDialogState(() {
                                          editingAgentIndex = null;
                                          editingAgentDraft = null;
                                          agentErrorText = null;
                                        });
                                      },
                                      child: Text('\u53d6\u6d88',
                                          style:
                                              TextStyle(color: theme.textSub)),
                                    ),
                                    const SizedBox(width: 8),
                                    ElevatedButton(
                                      onPressed: () {
                                        final _NewAgentDraft item =
                                            editingAgentDraft!;
                                        if (item.name.trim().isEmpty) {
                                          setDialogState(() => agentErrorText =
                                              '\u8bf7\u586b\u5199 Agent \u540d\u79f0');
                                          return;
                                        }
                                        if (!_modelSelectionExists(
                                            item.provider, item.model)) {
                                          setDialogState(() => agentErrorText =
                                              '\u8bf7\u5148\u9009\u62e9\u53ef\u7528\u6a21\u578b');
                                          return;
                                        }
                                        setDialogState(() {
                                          if (editingAgentIndex == null) {
                                            agents.add(item.copy());
                                          } else {
                                            agents[editingAgentIndex!] =
                                                item.copy();
                                          }
                                          editingAgentIndex = null;
                                          editingAgentDraft = null;
                                          agentErrorText = null;
                                        });
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: theme.accentColor,
                                        foregroundColor: theme.frameColor
                                                    .computeLuminance() >
                                                0.5
                                            ? const Color(0xFF101214)
                                            : Colors.white,
                                      ),
                                      child: const Text('\u4fdd\u5b58 Agent'),
                                    ),
                                  ],
                                ),
                                if (agentErrorText != null) ...<Widget>[
                                  const SizedBox(height: 6),
                                  Text(agentErrorText!,
                                      style: const TextStyle(
                                          color: Color(0xFFF07E89),
                                          fontSize: 12)),
                                ],
                              ],
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                    color: theme.panelColor,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: theme.panelEdge)),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text('\u534f\u4f5c\u6d41\u7a0b\u56fe',
                                        style: TextStyle(
                                            color: theme.textMain,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700)),
                                    const SizedBox(height: 8),
                                    CollaborationFlowTool(
                                      nodes: <FlowNodeItem>[
                                        const FlowNodeItem(
                                            id: 'user',
                                            label: '\u7528\u6237',
                                            avatar: 'U',
                                            isUser: true),
                                        ...agents.map(
                                            (_NewAgentDraft a) => FlowNodeItem(
                                                  id: a.draftId,
                                                  label: a.name.trim().isEmpty
                                                      ? '\u672a\u547d\u540d Agent'
                                                      : a.name.trim(),
                                                  avatar:
                                                      a.avatar.trim().isEmpty
                                                          ? 'A'
                                                          : a.avatar
                                                              .trim()
                                                              .substring(0, 1)
                                                              .toUpperCase(),
                                                )),
                                      ],
                                      links: flowLinks
                                          .map((_FlowLinkDraft l) =>
                                              FlowLinkItem(
                                                  fromId: l.fromId,
                                                  toId: l.toId))
                                          .toList(growable: false),
                                      positions: flowPositions,
                                      onChanged: (List<FlowLinkItem> links,
                                          Map<String, Offset> positions) {
                                        setDialogState(() {
                                          flowLinks
                                            ..clear()
                                            ..addAll(links.map(
                                                (FlowLinkItem l) =>
                                                    _FlowLinkDraft(
                                                        fromId: l.fromId,
                                                        toId: l.toId)));
                                          flowPositions
                                            ..clear()
                                            ..addAll(positions);
                                        });
                                      },
                                      panelColor: theme.popupBg,
                                      borderColor: theme.panelEdge,
                                      textColor: theme.textMain,
                                      subTextColor: theme.textSub,
                                      accentColor: theme.accentColor,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (errorText != null) ...<Widget>[
                        Text(errorText!,
                            style: const TextStyle(
                                color: Color(0xFFF07E89), fontSize: 12)),
                        const SizedBox(height: 8),
                      ],
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: <Widget>[
                          TextButton(
                              onPressed: () =>
                                  Navigator.of(dialogContext).pop(),
                              child: Text('\u53d6\u6d88',
                                  style: TextStyle(color: theme.textSub))),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: () {
                              final String name = sessionName.trim();
                              final List<_NewAgentDraft> validAgents = agents
                                  .where((_NewAgentDraft a) =>
                                      a.name.trim().isNotEmpty)
                                  .toList(growable: false);
                              if (name.isEmpty) {
                                setDialogState(() => errorText =
                                    '\u8bf7\u586b\u5199\u4f1a\u8bdd\u540d\u79f0');
                                return;
                              }
                              if (validAgents.isEmpty) {
                                setDialogState(() => errorText =
                                    '\u8bf7\u81f3\u5c11\u4fdd\u7559\u4e00\u4e2a Agent');
                                return;
                              }
                              final String resolvedOrchestratorDraftId =
                                  validAgents.any(
                                (_NewAgentDraft item) =>
                                    item.draftId == orchestratorAgentDraftId,
                              )
                                      ? orchestratorAgentDraftId
                                      : '';
                              Navigator.of(dialogContext).pop(
                                _NewSessionDraft(
                                  title: name,
                                  conversationStyle:
                                      conversationStyle.trim().isEmpty
                                          ? '\u591a\u52a9\u624b\u534f\u4f5c'
                                          : conversationStyle.trim(),
                                  agents: validAgents,
                                  orchestratorAgentDraftId:
                                      resolvedOrchestratorDraftId,
                                  flowLinks: flowLinks
                                      .where((_FlowLinkDraft l) =>
                                          (l.fromId == 'user' ||
                                              validAgents.any(
                                                  (_NewAgentDraft a) =>
                                                      a.draftId == l.fromId)) &&
                                          (l.toId == 'user' ||
                                              validAgents.any(
                                                  (_NewAgentDraft a) =>
                                                      a.draftId == l.toId)) &&
                                          l.fromId != l.toId)
                                      .map((_FlowLinkDraft l) => l.copy())
                                      .toList(growable: false),
                                  flowPositions: <String, Offset>{
                                    for (final MapEntry<String, Offset> e
                                        in flowPositions.entries)
                                      e.key: e.value
                                  },
                                ),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: theme.accentColor,
                              foregroundColor:
                                  theme.frameColor.computeLuminance() > 0.5
                                      ? const Color(0xFF101214)
                                      : Colors.white,
                            ),
                            child: Text(confirmText),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildAgentSummaryCard({
    required HomeThemeStyle theme,
    required _NewAgentDraft draft,
    required VoidCallback onEdit,
    required VoidCallback onRemove,
  }) {
    final String avatar = draft.avatar.trim().isEmpty
        ? 'A'
        : draft.avatar.trim().substring(0, 1).toUpperCase();
    final String modelLabel =
        '${_channelName(draft.provider)} \u00b7 ${draft.model}';
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: theme.panelColor,
          border: Border.all(color: theme.panelEdge),
          borderRadius: BorderRadius.circular(12)),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(children: <Widget>[
              CircleAvatar(
                radius: 16,
                backgroundColor: theme.avatarBg,
                backgroundImage: draft.avatarImageBytes == null
                    ? null
                    : MemoryImage(draft.avatarImageBytes!),
                child: draft.avatarImageBytes != null
                    ? null
                    : Text(avatar,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                          draft.name.trim().isEmpty
                              ? '\u672a\u547d\u540d Agent'
                              : draft.name.trim(),
                          style: TextStyle(
                              color: theme.textMain,
                              fontSize: 14,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text(modelLabel,
                          style: TextStyle(color: theme.textSub, fontSize: 12)),
                    ]),
              ),
            ]),
            const SizedBox(height: 8),
            if (draft.duty.trim().isNotEmpty)
              Text('\u804c\u8d23\uff1a${draft.duty.trim()}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: theme.textSub, fontSize: 12)),
            if (draft.prompt.trim().isNotEmpty) ...<Widget>[
              const SizedBox(height: 4),
              Text('\u63d0\u793a\u8bcd\uff1a${draft.prompt.trim()}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: theme.textSub, fontSize: 12)),
            ],
            if (draft.skillNames.isNotEmpty) ...<Widget>[
              const SizedBox(height: 4),
              Text(
                '\u6280\u80fd\uff1a${draft.skillNames.join('\u3001')}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: theme.textSub, fontSize: 12),
              ),
            ],
            Row(mainAxisAlignment: MainAxisAlignment.end, children: <Widget>[
              IconButton(
                  onPressed: onEdit,
                  icon:
                      Icon(Icons.edit_outlined, color: theme.textSub, size: 18),
                  tooltip: '\u7f16\u8f91 Agent'),
              IconButton(
                  onPressed: onRemove,
                  icon: const Icon(Icons.delete_outline_rounded,
                      color: Color(0xFFE27783), size: 18),
                  tooltip: '\u5220\u9664 Agent'),
            ]),
          ]),
    );
  }
}
