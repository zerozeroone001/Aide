part of '../../../home_page.dart';

extension _HomeOperationsSection on _HomePageState {
  Widget _buildTaskPage(HomeThemeStyle theme) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '任务管理',
                      style: TextStyle(
                        color: theme.textMain,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text('任务卡片视图，可快速新增和删除。', style: TextStyle(color: theme.textSub)),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: () => _addTask(theme),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('新增任务'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final int columns = constraints.maxWidth >= 1200
                  ? 4
                  : constraints.maxWidth >= 900
                      ? 3
                      : constraints.maxWidth >= 620
                          ? 2
                          : 1;
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _taskItems.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.24,
                ),
                itemBuilder: (BuildContext context, int index) {
                  return _buildTaskCard(theme, _taskItems[index]);
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTaskCard(HomeThemeStyle theme, _TaskItem task) {
    final Color cardColor = Color(task.colorValue);
    final bool darkBg = cardColor.computeLuminance() < 0.5;
    final Color primaryText = darkBg ? const Color(0xFFF3F7FB) : const Color(0xFF12161A);
    final Color secondaryText = darkBg ? const Color(0xFFD4E0EA) : const Color(0xFF3D4752);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.panelEdge),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  task.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: primaryText,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _taskStatusBackground(task.status),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: _taskStatusColor(task.status)),
                ),
                child: Text(
                  _taskStatusLabel(task.status),
                  style: TextStyle(
                    color: _taskStatusColor(task.status),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${task.vendor} -> ${task.model}',
            style: TextStyle(color: secondaryText, fontSize: 12),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: Text(
              task.description,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: primaryText, height: 1.35),
            ),
          ),
          Text('执行时间 ${task.runAt}', style: TextStyle(color: secondaryText, fontSize: 12)),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => _deleteTask(task, theme),
              style: TextButton.styleFrom(
                foregroundColor: darkBg ? const Color(0xFFFFB4B4) : const Color(0xFF9B2533),
              ),
              icon: const Icon(Icons.delete_outline_rounded, size: 16),
              label: const Text('删除'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _addTask(HomeThemeStyle theme) async {
    final DateTime now = DateTime.now();
    final String mm = now.month.toString().padLeft(2, '0');
    final String dd = now.day.toString().padLeft(2, '0');
    final String hh = now.hour.toString().padLeft(2, '0');
    final String mi = now.minute.toString().padLeft(2, '0');

    setState(() {
      _taskItems.insert(
        0,
        _TaskItem(
          id: 'task_${now.microsecondsSinceEpoch}',
          name: '新建任务',
          vendor: 'OpenAI',
          model: 'gpt-5.4',
          checklist: '',
          description: '待完善任务描述',
          runAt: '${now.year}-$mm-$dd $hh:$mi',
          status: 'pending',
          colorValue: theme.accentColor.value,
        ),
      );
    });

    await _syncAssistantTaskDataSnapshot();
  }

  Future<void> _deleteTask(_TaskItem task, HomeThemeStyle theme) async {
    final bool? sure = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: theme.popupBg,
          title: Text('删除任务', style: TextStyle(color: theme.textMain)),
          content: Text('确认删除任务 ${task.name} 吗？', style: TextStyle(color: theme.textSub)),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('删除'),
            ),
          ],
        );
      },
    );

    if (sure != true) return;
    setState(() {
      _taskItems.removeWhere((_TaskItem item) => item.id == task.id);
    });

    await _syncAssistantTaskDataSnapshot();
  }

  String _taskStatusLabel(String status) {
    switch (status) {
      case 'running':
        return '执行中';
      case 'success':
        return '成功';
      case 'failed':
        return '失败';
      default:
        return '待执行';
    }
  }

  Color _taskStatusColor(String status) {
    switch (status) {
      case 'running':
        return const Color(0xFF7AC7FF);
      case 'success':
        return const Color(0xFF93EFBF);
      case 'failed':
        return const Color(0xFFFFB4B4);
      default:
        return const Color(0xFFF2C878);
    }
  }

  Color _taskStatusBackground(String status) {
    switch (status) {
      case 'running':
        return const Color(0xFF1E3C4D);
      case 'success':
        return const Color(0xFF1F4335);
      case 'failed':
        return const Color(0xFF532731);
      default:
        return const Color(0xFF4B3C21);
    }
  }
}
