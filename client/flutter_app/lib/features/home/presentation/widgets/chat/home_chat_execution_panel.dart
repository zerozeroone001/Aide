part of '../../../home_page.dart';

extension _HomeChatExecutionPanel on _HomePageState {
  Widget _buildChatAvatar(
    HomeThemeStyle theme,
    _ChatMessage message,
    bool fromUser,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (fromUser)
          Text(
            message.agentName,
            style: TextStyle(
              color: theme.textMain,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        if (fromUser) const SizedBox(width: 8),
        CircleAvatar(
          radius: 16,
          backgroundColor: fromUser
              ? theme.accentColor.withValues(alpha: 0.85)
              : theme.avatarBg,
          backgroundImage: message.avatarImageBytes == null
              ? null
              : MemoryImage(message.avatarImageBytes!),
          child: message.avatarImageBytes != null
              ? null
              : Text(
                  message.avatar,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
        ),
        if (!fromUser) const SizedBox(width: 8),
        if (!fromUser)
          Text(
            message.agentName,
            style: TextStyle(
              color: theme.textMain,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
      ],
    );
  }

  Widget _buildExecutionPanel(HomeThemeStyle theme) {
    final String orchestratorId = _activeOrchestratorAgent?.id ?? '';
    final List<_SessionAgent> executionAgents = _activeSession.agents
        .where((_SessionAgent item) => item.id != orchestratorId)
        .toList(growable: true);
    if (executionAgents.isEmpty) {
      executionAgents.addAll(_activeSession.agents);
    }
    final bool orbActive = _sendingChatMessage ||
        _orchestratorSteps.any((_ThoughtStep item) => item.status == 'running');

    return Container(
      decoration: BoxDecoration(
        color: theme.popupBg,
        border: Border.all(color: theme.panelEdge),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: <Widget>[
          Container(
            width: double.infinity,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: theme.panelColor,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(12)),
              border: Border(bottom: BorderSide(color: theme.panelEdge)),
            ),
            child: Tooltip(
              message: _orchestratorPanelTitle,
              child: _OrchestratorStatusOrb(
                active: orbActive,
                size: 36,
              ),
            ),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final double stepsHeight = constraints.maxHeight * 0.2;
                final double upperHeight = (constraints.maxHeight - stepsHeight)
                    .clamp(0.0, double.infinity)
                    .toDouble();
                return Column(
                  children: <Widget>[
                    SizedBox(
                      height: upperHeight,
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          children: <Widget>[
                            _buildOrchestratorBlock(
                              theme: theme,
                              title: 'Intent',
                              body: _orchestratorIntentText,
                            ),
                            const SizedBox(height: 8),
                            _buildOrchestratorBlock(
                              theme: theme,
                              title: 'Reasoning Chain',
                              body: _orchestratorChainText,
                            ),
                          ],
                        ),
                      ),
                    ),
                    Container(
                      height: stepsHeight,
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                      decoration: BoxDecoration(
                        color: theme.panelColor,
                        border: Border(
                          top: BorderSide(color: theme.panelEdge),
                        ),
                        borderRadius: const BorderRadius.vertical(
                          bottom: Radius.circular(12),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Text(
                                'Execution Steps',
                                style: TextStyle(
                                  color: theme.textMain,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                ),
                              ),
                              const Spacer(),
                              IconButton(
                                onPressed: () =>
                                    _showCurrentSessionRecordDialog(
                                  theme,
                                ),
                                tooltip: '查看当前会话记录',
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                  minWidth: 20,
                                  minHeight: 20,
                                ),
                                icon: Icon(
                                  Icons.access_time_rounded,
                                  size: 16,
                                  color: theme.textSub,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Expanded(
                            child: executionAgents.isEmpty
                                ? Align(
                                    alignment: Alignment.topLeft,
                                    child: Text(
                                      'No agent configured.',
                                      style: TextStyle(
                                        color: theme.textSub,
                                        fontSize: 12,
                                      ),
                                    ),
                                  )
                                : ListView.separated(
                                    itemCount: executionAgents.length,
                                    padding: EdgeInsets.zero,
                                    separatorBuilder:
                                        (BuildContext context, int index) =>
                                            const SizedBox(height: 6),
                                    itemBuilder:
                                        (BuildContext context, int index) {
                                      final _SessionAgent agent =
                                          executionAgents[index];
                                      final _ThoughtStep? latestStep =
                                          _latestStepForAgent(agent.id);
                                      final bool isActive =
                                          latestStep?.status == 'running';
                                      final String name =
                                          agent.name.trim().isEmpty
                                              ? agent.id
                                              : agent.name.trim();
                                      return _buildExecutionAgentTile(
                                        theme: theme,
                                        agentName: name,
                                        isActive: isActive,
                                        duration: latestStep?.duration ?? '--',
                                      );
                                    },
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrchestratorBlock({
    required HomeThemeStyle theme,
    required String title,
    required String body,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: theme.panelColor,
        border: Border.all(color: theme.panelEdge),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: TextStyle(
              color: theme.textMain,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            style: TextStyle(
              color: theme.textSub,
              fontSize: 12,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExecutionAgentTile({
    required HomeThemeStyle theme,
    required String agentName,
    required bool isActive,
    required String duration,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      decoration: BoxDecoration(
        color: theme.popupBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: theme.panelEdge),
      ),
      child: Row(
        children: <Widget>[
          _OrchestratorStatusOrb(
            active: isActive,
            size: 17,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              agentName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: theme.textMain,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            duration,
            style: TextStyle(
              color: theme.textSub,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  _ThoughtStep? _latestStepForAgent(String agentId) {
    for (int i = _orchestratorSteps.length - 1; i >= 0; i--) {
      final _ThoughtStep step = _orchestratorSteps[i];
      if (step.agentId == agentId) {
        return step;
      }
    }
    return null;
  }

  String _formatChatRecordDate(DateTime date) {
    final String y = date.year.toString().padLeft(4, '0');
    final String m = date.month.toString().padLeft(2, '0');
    final String d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Future<void> _showCurrentSessionRecordDialog(HomeThemeStyle theme) async {
    DateTime selectedDate = DateTime.now();
    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setDialogState) {
            final List<_SessionMessage> records = _messagesOnDate(
              _activeSession.messages,
              selectedDate,
            )..sort((a, b) {
                final DateTime? ad = _resolveMessageCreatedAt(a);
                final DateTime? bd = _resolveMessageCreatedAt(b);
                if (ad == null && bd == null) return 0;
                if (ad == null) return 1;
                if (bd == null) return -1;
                return bd.compareTo(ad);
              });

            return Dialog(
              backgroundColor: theme.popupBg,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: theme.panelEdge),
              ),
              child: ConstrainedBox(
                constraints:
                    const BoxConstraints(maxWidth: 760, maxHeight: 620),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Icon(
                            Icons.access_time_rounded,
                            size: 18,
                            color: theme.textSub,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '当前会话记录',
                            style: TextStyle(
                              color: theme.textMain,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            onPressed: () => Navigator.of(dialogContext).pop(),
                            icon:
                                Icon(Icons.close_rounded, color: theme.textSub),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: <Widget>[
                          Text(
                            '日期：${_formatChatRecordDate(selectedDate)}',
                            style:
                                TextStyle(color: theme.textSub, fontSize: 12),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton.icon(
                            onPressed: () async {
                              final DateTime? picked = await showDatePicker(
                                context: context,
                                initialDate: selectedDate,
                                firstDate: DateTime(2020, 1, 1),
                                lastDate: DateTime(2100, 12, 31),
                              );
                              if (picked == null) return;
                              setDialogState(() {
                                selectedDate = picked;
                              });
                            },
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: theme.panelEdge),
                              foregroundColor: theme.textMain,
                            ),
                            icon: const Icon(Icons.event_outlined, size: 16),
                            label: const Text('选择日期'),
                          ),
                          const Spacer(),
                          Text(
                            '共 ${records.length} 条',
                            style:
                                TextStyle(color: theme.textSub, fontSize: 12),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Expanded(
                        child: Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: theme.panelColor,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: theme.panelEdge),
                          ),
                          child: records.isEmpty
                              ? Center(
                                  child: Text(
                                    '当天无记录',
                                    style: TextStyle(
                                      color: theme.textSub,
                                      fontSize: 13,
                                    ),
                                  ),
                                )
                              : ListView.separated(
                                  padding: const EdgeInsets.all(10),
                                  itemCount: records.length,
                                  separatorBuilder:
                                      (BuildContext context, int index) =>
                                          const SizedBox(height: 8),
                                  itemBuilder:
                                      (BuildContext context, int index) {
                                    final _SessionMessage item = records[index];
                                    final bool isUser = item.role == 'user';
                                    final String preview =
                                        item.content.trim().isEmpty
                                            ? '(空内容)'
                                            : item.content
                                                .trim()
                                                .replaceAll('\n', ' ');
                                    return Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: theme.popupBg,
                                        borderRadius: BorderRadius.circular(8),
                                        border:
                                            Border.all(color: theme.panelEdge),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: <Widget>[
                                          Text(
                                            '${isUser ? '用户' : 'Agent'} · ${item.time}',
                                            style: TextStyle(
                                              color: theme.textSub,
                                              fontSize: 11,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            preview,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: theme.textMain,
                                              fontSize: 13,
                                              height: 1.4,
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: <Widget>[
                          OutlinedButton.icon(
                            onPressed: () async {
                              final int removed =
                                  await _clearCurrentSessionRecordsByDate(
                                selectedDate,
                              );
                              if (!mounted) return;
                              ScaffoldMessenger.of(this.context).showSnackBar(
                                SnackBar(content: Text('已删除当天 $removed 条记录')),
                              );
                              setDialogState(() {});
                            },
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: theme.panelEdge),
                              foregroundColor: theme.textMain,
                            ),
                            icon:
                                const Icon(Icons.event_busy_outlined, size: 16),
                            label: const Text('删除当天'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () async {
                              final int removed =
                                  await _clearCurrentSessionRecordsByMonth(
                                selectedDate,
                              );
                              if (!mounted) return;
                              ScaffoldMessenger.of(this.context).showSnackBar(
                                SnackBar(content: Text('已删除当月 $removed 条记录')),
                              );
                              setDialogState(() {});
                            },
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: theme.panelEdge),
                              foregroundColor: theme.textMain,
                            ),
                            icon: const Icon(Icons.calendar_month_outlined,
                                size: 16),
                            label: const Text('删除当月'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () async {
                              final bool? sure = await showDialog<bool>(
                                context: dialogContext,
                                builder: (BuildContext confirmContext) {
                                  return AlertDialog(
                                    title: const Text('清空当前会话记录'),
                                    content: const Text('仅清空当前会话的聊天记录，是否继续？'),
                                    actions: <Widget>[
                                      TextButton(
                                        onPressed: () => Navigator.of(
                                          confirmContext,
                                        ).pop(false),
                                        child: const Text('取消'),
                                      ),
                                      FilledButton(
                                        onPressed: () => Navigator.of(
                                          confirmContext,
                                        ).pop(true),
                                        child: const Text('确认'),
                                      ),
                                    ],
                                  );
                                },
                              );
                              if (sure != true) return;
                              final int removed =
                                  await _clearAllCurrentSessionRecords();
                              if (!mounted) return;
                              ScaffoldMessenger.of(this.context).showSnackBar(
                                SnackBar(content: Text('已清空当前会话 $removed 条记录')),
                              );
                              setDialogState(() {});
                            },
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Color(0xFFD1767E)),
                              foregroundColor: const Color(0xFFD1767E),
                            ),
                            icon: const Icon(Icons.delete_forever_outlined,
                                size: 16),
                            label: const Text('清空当前会话'),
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
}
