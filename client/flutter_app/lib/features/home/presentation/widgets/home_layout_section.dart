part of '../../home_page.dart';

extension _HomeLayoutSection on _HomePageState {
  Widget _buildSidebar(HomeThemeStyle theme) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: _sidebarCollapsed ? 80 : 250,
      decoration: BoxDecoration(
        color: theme.panelColor,
        border: Border(right: BorderSide(color: theme.panelEdge)),
      ),
      child: Column(
        children: <Widget>[
          SizedBox(
            height: 72,
            child: Row(
              children: <Widget>[
                SizedBox(width: _sidebarCollapsed ? 0 : 16),
                Icon(Icons.hub_rounded, color: theme.textMain),
                if (!_sidebarCollapsed) ...<Widget>[
                  const SizedBox(width: 10),
                  Text(
                    'Aide',
                    style: TextStyle(
                      color: theme.textMain,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const Spacer(),
                IconButton(
                  onPressed: () {
                    setState(() {
                      _sidebarCollapsed = !_sidebarCollapsed;
                    });
                  },
                  icon: Icon(
                    _sidebarCollapsed
                        ? Icons.keyboard_double_arrow_right_rounded
                        : Icons.keyboard_double_arrow_left_rounded,
                    color: theme.textSub,
                  ),
                ),
                const SizedBox(width: 8),
              ],
            ),
          ),
          Divider(height: 1, color: theme.panelEdge),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
              itemCount: _menus.length,
              itemBuilder: (BuildContext context, int index) {
                final _MenuItem item = _menus[index];

                final bool selected = _selectedMenu == index;

                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () {
                      setState(() => _selectedMenu = index);
                      if (index == 0) {
                        unawaited(_refreshSystemMonitorSnapshot());
                      }
                      if (index == 1) {
                        _assistantInitialScrollPending = true;
                      }
                      if (index == 2) {
                        _chatInitialScrollPending = true;
                      }
                      if (index == 6 && _settingsTabIndex == 1) {
                        unawaited(_refreshDataHomeFiles(force: true));
                      }
                    },
                    child: Container(
                      height: 44,
                      padding: EdgeInsets.only(
                        left: _sidebarCollapsed ? 0 : 12,
                        right: 12,
                      ),
                      decoration: BoxDecoration(
                        color: selected ? theme.selectedBg : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisAlignment: _sidebarCollapsed
                            ? MainAxisAlignment.center
                            : MainAxisAlignment.start,
                        children: <Widget>[
                          Icon(
                            item.icon,
                            size: 20,
                            color: selected ? theme.textMain : theme.textSub,
                          ),
                          if (!_sidebarCollapsed) ...<Widget>[
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                item.title,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color:
                                      selected ? theme.textMain : theme.textSub,
                                  fontWeight: selected
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Divider(height: 1, color: theme.panelEdge),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(left: 22),
                child: InkWell(
                  key: _avatarAnchorKey,
                  borderRadius: BorderRadius.circular(20),
                  onTap: _showAvatarMenu,
                  child: CircleAvatar(
                    radius: 16,
                    backgroundColor: theme.avatarBg,
                    child: const Text(
                      'O',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar(HomeThemeStyle theme) {
    return Container(
      height: 72,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: theme.topBarColor,
        border: Border(bottom: BorderSide(color: theme.panelEdge)),
      ),
      child: Row(
        children: <Widget>[
          if (_selectedMenu == 2)
            _buildConversationSwitcher(theme)
          else
            _buildTopBarTitle(theme),
          const Spacer(),
          if (_selectedMenu == 1)
            Row(
              children: <Widget>[
                IconButton(
                  tooltip: '查看助理记录',
                  onPressed: () => _showAssistantRecordDialog(theme),
                  icon: Icon(
                    Icons.access_time_rounded,
                    color: theme.textSub,
                    size: 20,
                  ),
                ),
                IconButton(
                  tooltip: _assistantProfilePanelCollapsed
                      ? '\u67e5\u770b\u52a9\u624b\u914d\u7f6e'
                      : '\u9690\u85cf\u52a9\u624b\u914d\u7f6e',
                  onPressed: () {
                    setState(() {
                      _assistantProfilePanelCollapsed =
                          !_assistantProfilePanelCollapsed;
                    });
                  },
                  icon: Icon(
                    _assistantProfilePanelCollapsed
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    color: theme.textSub,
                    size: 20,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  String _formatRecordDate(DateTime date) {
    final String y = date.year.toString().padLeft(4, '0');
    final String m = date.month.toString().padLeft(2, '0');
    final String d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Future<void> _showAssistantRecordDialog(HomeThemeStyle theme) async {
    DateTime selectedDate = DateTime.now();
    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setDialogState) {
            final List<_SessionMessage> records =
                _messagesOnDate(_assistantMessages, selectedDate)
                  ..sort((a, b) {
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
                            '助理记录',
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
                            '日期：${_formatRecordDate(selectedDate)}',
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
                                            '${isUser ? '用户' : '助理'} · ${item.time}',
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
                                  await _clearAssistantRecordsByDate(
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
                                  await _clearAssistantRecordsByMonth(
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
                                    title: const Text('清空助理记录'),
                                    content: const Text('将清空助理页面全部聊天记录，是否继续？'),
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
                                  await _clearAllAssistantRecords();
                              if (!mounted) return;
                              ScaffoldMessenger.of(this.context).showSnackBar(
                                SnackBar(content: Text('已清空助理记录 $removed 条')),
                              );
                              setDialogState(() {});
                            },
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Color(0xFFD1767E)),
                              foregroundColor: const Color(0xFFD1767E),
                            ),
                            icon: const Icon(Icons.delete_forever_outlined,
                                size: 16),
                            label: const Text('清空全部'),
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

  Widget _buildTopBarTitle(HomeThemeStyle theme) {
    return Text(
      _menus[_selectedMenu].title,
      style: TextStyle(
        color: theme.textMain,
        fontSize: 20,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _buildConversationSwitcher(HomeThemeStyle theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: theme.panelColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: theme.panelEdge),
      ),
      child: MenuAnchor(
        alignmentOffset: const Offset(0, 8),
        menuChildren: <Widget>[
          Container(
            width: 340,
            constraints: const BoxConstraints(maxHeight: 420),
            decoration: BoxDecoration(
              color: theme.panelColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: theme.panelEdge),
            ),
            child: Builder(
              builder: (BuildContext menuContext) {
                final MenuController controller =
                    MenuController.maybeOf(menuContext)!;

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          children: <Widget>[
                            for (int i = 0; i < _conversations.length; i++)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(8),
                                  onTap: () {
                                    controller.close();

                                    setState(() => _selectedConversation = i);
                                  },
                                  child: Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _selectedConversation == i
                                          ? theme.selectedBg
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: _selectedConversation == i
                                            ? theme.accentColor
                                                .withValues(alpha: 0.45)
                                            : theme.panelEdge
                                                .withValues(alpha: 0.2),
                                      ),
                                    ),
                                    child: Row(
                                      children: <Widget>[
                                        Expanded(
                                          child: Text(
                                            _conversations[i],
                                            style: TextStyle(
                                              color: theme.textMain,
                                              fontSize: 13,
                                              fontWeight:
                                                  _selectedConversation == i
                                                      ? FontWeight.w700
                                                      : FontWeight.w500,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        InkWell(
                                          borderRadius:
                                              BorderRadius.circular(16),
                                          onTap: () async {
                                            controller.close();

                                            await _showEditConversationDialog(
                                                theme, i);
                                          },
                                          child: Padding(
                                            padding: const EdgeInsets.all(4),
                                            child: Icon(
                                              Icons.edit_outlined,
                                              size: 16,
                                              color: theme.textSub,
                                            ),
                                          ),
                                        ),
                                        InkWell(
                                          borderRadius:
                                              BorderRadius.circular(16),
                                          onTap: _sessions.length <= 1
                                              ? null
                                              : () async {
                                                  setState(() {
                                                    _sessionItems.removeAt(i);

                                                    if (_selectedConversation >=
                                                        _sessionItems.length) {
                                                      _selectedConversation =
                                                          _sessionItems.length -
                                                              1;
                                                    } else if (_selectedConversation >
                                                        i) {
                                                      _selectedConversation--;
                                                    }
                                                  });

                                                  await _persistConversationSessions();
                                                },
                                          child: Padding(
                                            padding: const EdgeInsets.all(4),
                                            child: Icon(
                                              Icons.delete_outline_rounded,
                                              size: 16,
                                              color: _sessions.length <= 1
                                                  ? theme.textSub
                                                      .withValues(alpha: 0.35)
                                                  : const Color(0xFFE27783),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    Divider(height: 1, color: theme.panelEdge),
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            controller.close();

                            await _showNewConversationDialog(theme);
                          },
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: theme.panelEdge),
                            foregroundColor: theme.textMain,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('新增会话'),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
        builder: (
          BuildContext context,
          MenuController controller,
          Widget? child,
        ) {
          return InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () {
              if (controller.isOpen) {
                controller.close();
              } else {
                controller.open();
              }
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    _conversations[_selectedConversation],
                    style: TextStyle(
                      color: theme.textMain,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    controller.isOpen
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: theme.textSub,
                    size: 18,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildMainContent(HomeThemeStyle theme) {
    switch (_selectedMenu) {
      case 0:
        return _buildDashboard(theme);

      case 1:
        return _buildAssistantPage(theme);

      case 2:
        return _buildChatPage(theme);

      case 3:
        return _buildSkillPage(theme);

      case 4:
        return _buildTaskPage(theme);

      case 5:
        return _buildModelPage(theme);

      case 6:
        return _buildSettingsPage(theme);

      default:
        return _buildPlaceholder(theme);
    }
  }

  Widget _buildPlaceholder(HomeThemeStyle theme) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.build_circle_outlined, size: 42, color: theme.textSub),
          const SizedBox(height: 10),
          Text(
            '璇ラ〉闈㈠缓璁句腑',
            style: TextStyle(
              color: theme.textMain,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text('鏈嶅姟鐘舵€? $status', style: TextStyle(color: theme.textSub)),
        ],
      ),
    );
  }

  Future<void> _showAvatarMenu() async {
    final RenderBox? anchor =
        _avatarAnchorKey.currentContext?.findRenderObject() as RenderBox?;

    if (anchor == null) return;

    final OverlayState? overlay = Overlay.of(context);

    if (overlay == null) return;

    final Offset topLeft = anchor.localToGlobal(Offset.zero,
        ancestor: overlay.context.findRenderObject());

    final Offset bottomRight = anchor.localToGlobal(
        anchor.size.bottomRight(Offset.zero),
        ancestor: overlay.context.findRenderObject());

    final String? selected = await showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(
        topLeft.dx,
        bottomRight.dy + 8,
        overlay.context.size!.width - bottomRight.dx,
        overlay.context.size!.height - topLeft.dy,
      ),
      color: _currentTheme.popupBg,
      items: <PopupMenuEntry<String>>[
        PopupMenuItem<String>(
          value: 'profile',
          child: Row(
            children: <Widget>[
              Icon(Icons.person_outline_rounded,
                  color: _currentTheme.popupIcon, size: 18),
              const SizedBox(width: 10),
              Text('系统配置', style: TextStyle(color: _currentTheme.popupText)),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'theme',
          child: Row(
            children: <Widget>[
              Icon(Icons.palette_outlined,
                  color: _currentTheme.popupIcon, size: 18),
              const SizedBox(width: 10),
              Text('主题切换', style: TextStyle(color: _currentTheme.popupText)),
            ],
          ),
        ),
      ],
    );

    if (!mounted || selected == null) return;

    if (selected == 'profile') {
      setState(() {
        _selectedMenu = 6;
      });

      return;
    }

    if (selected == 'theme') {
      await _showThemePickerDialog();
    }
  }
}
