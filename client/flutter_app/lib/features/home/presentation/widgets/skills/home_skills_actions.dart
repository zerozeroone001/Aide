part of '../../../home_page.dart';

extension _HomeSkillsActions on _HomePageState {
  Future<void> _openSkillEditor(_SkillItem item) async {
    if (item.installedPath.trim().isEmpty) {
      _showSkillImportMessage('当前技能未安装到本地目录，无法编辑');
      return;
    }
    final _SkillEditorSeed? seed = await _readSkillEditorSeed(item);
    if (seed == null) {
      _showSkillImportMessage('读取技能失败，请先重新导入');
      return;
    }

    _skillNameController.text = seed.name;
    _skillDescriptionController.text = seed.description;
    _skillWorkflowController.text = seed.workflow;
    _skillDraftSource = seed.source;
    _editingSkillOriginalName = seed.originalName;
    _draftHasScripts = seed.hasScripts;
    _draftHasReferences = seed.hasReferences;
    _draftHasAssets = seed.hasAssets;
    _skillAnalysisSummary = '已加载技能 ${seed.name}，保存后将热更新。';
    _draftFiles
      ..clear()
      ..addAll(seed.files);

    final int skillMdIndex = _draftFiles
        .indexWhere((_SkillDraftFile file) => file.path == 'SKILL.md');
    _skillPreviewMarkdown =
        skillMdIndex >= 0 ? _draftFiles[skillMdIndex].content : '';
    if (_draftFiles.isNotEmpty) {
      _selectedDraftFilePath = _draftFiles.first.path;
      _selectDraftFile(_selectedDraftFilePath);
    }

    if (mounted) {
      setState(() {
        _skillTabIndex = 2;
      });
    }
  }

  Future<void> _deleteSkillItem(HomeThemeStyle theme, _SkillItem item) async {
    if (item.installedPath.trim().isEmpty) {
      _showSkillImportMessage('该技能没有本地安装目录，无法删除');
      return;
    }

    final bool confirmed = await showDialog<bool>(
          context: context,
          builder: (BuildContext dialogContext) {
            return AlertDialog(
              backgroundColor: theme.popupBg,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: theme.panelEdge),
              ),
              title: Text('删除技能', style: TextStyle(color: theme.textMain)),
              content: Text(
                '确认删除技能 ${item.name} 吗？该操作不可恢复。',
                style: TextStyle(color: theme.textSub),
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: Text('取消', style: TextStyle(color: theme.textSub)),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  child: const Text('删除'),
                ),
              ],
            );
          },
        ) ??
        false;

    if (!confirmed) return;

    try {
      await _uninstallSkill(item);
      await _loadSkillsFromStorage();
      await _syncAssistantSkillDataSnapshot();
      _showSkillImportMessage('技能已删除并热更新');
    } catch (error) {
      _showSkillImportMessage('删除失败: $error');
    }
  }

  Future<void> _saveVisualSkill() async {
    final String name = _skillNameController.text.trim();
    final String description = _skillDescriptionController.text.trim();
    final String originalName = _editingSkillOriginalName.trim();
    final RegExp namePattern = RegExp(r'^[a-z0-9-]{1,64}$');

    if (!namePattern.hasMatch(name)) {
      _showSkillImportMessage('name 不合法，需满足 [a-z0-9-]，长度不超过 64');
      return;
    }
    if (description.isEmpty) {
      _showSkillImportMessage('description 不能为空');
      return;
    }
    if (_skillPreviewMarkdown.isEmpty || _draftFiles.isEmpty) {
      _showSkillImportMessage('请先生成草稿');
      return;
    }
    if (!_draftFiles.any((_SkillDraftFile file) => file.path == 'SKILL.md')) {
      _showSkillImportMessage('草稿缺少 SKILL.md，无法保存');
      return;
    }
    if (originalName.isNotEmpty && originalName != name) {
      _showSkillImportMessage('编辑模式暂不支持重命名技能');
      return;
    }

    try {
      _syncSkillDraftFrontmatter(
        name: name,
        description: description,
      );
      await _installVisualSkillDraft(
        name: name,
        description: description,
        source: _skillDraftSource,
        files: List<_SkillDraftFile>.from(_draftFiles),
        hasScripts: _draftHasScripts,
        hasReferences: _draftHasReferences,
        hasAssets: _draftHasAssets,
        clearExisting: originalName.isEmpty,
      );
      await _loadSkillsFromStorage();
      await _syncAssistantSkillDataSnapshot();
      if (mounted) {
        setState(() {
          _editingSkillOriginalName = name;
          _skillTabIndex = 0;
        });
      }
      _showSkillImportMessage('可视化 Skill 已保存并热更新');
    } catch (error) {
      _showSkillImportMessage('Skill 保存失败: $error');
    }
  }

  void _syncSkillDraftFrontmatter({
    required String name,
    required String description,
  }) {
    final int index = _draftFiles
        .indexWhere((_SkillDraftFile file) => file.path == 'SKILL.md');
    if (index < 0) return;

    final _SkillDraftFile current = _draftFiles[index];
    final String nextContent = _upsertSkillFrontmatter(
      current.content,
      name: name,
      description: description,
    );
    if (nextContent == current.content) {
      _skillPreviewMarkdown = nextContent;
      return;
    }

    _draftFiles[index] = current.copyWith(content: nextContent);
    _skillPreviewMarkdown = nextContent;
    if (_selectedDraftFilePath == 'SKILL.md') {
      _updatingDraftFileContent = true;
      _draftFileContentController.text = nextContent;
      _updatingDraftFileContent = false;
    }
  }

  String _upsertSkillFrontmatter(
    String markdown, {
    required String name,
    required String description,
  }) {
    final String normalized = markdown.replaceAll('\r\n', '\n');
    if (normalized.startsWith('---\n')) {
      final int end = normalized.indexOf('\n---', 4);
      if (end > 0) {
        final String existingYaml = normalized.substring(4, end).trim();
        final List<String> preserved = <String>[];
        for (final String line in existingYaml.split('\n')) {
          final String trimmed = line.trimRight();
          final int idx = trimmed.indexOf(':');
          if (idx <= 0) continue;
          final String key = trimmed.substring(0, idx).trim().toLowerCase();
          if (key == 'name' || key == 'description') continue;
          preserved.add(trimmed);
        }

        final StringBuffer buffer = StringBuffer()
          ..writeln('---')
          ..writeln('name: $name')
          ..writeln('description: $description');
        for (final String line in preserved) {
          buffer.writeln(line);
        }
        buffer.write('---');

        final String suffix = normalized.substring(end + 4);
        if (suffix.isNotEmpty && !suffix.startsWith('\n')) {
          buffer.write('\n');
        }
        buffer.write(suffix);
        return buffer.toString();
      }
    }

    if (normalized.trim().isEmpty) {
      return '''
---
name: $name
description: $description
---
'''
          .trim();
    }
    return '''
---
name: $name
description: $description
---

$normalized
'''
        .trim();
  }

  String _slugifySkillName(String input) {
    final String normalized = input
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\u4e00-\u9fa5\s-]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    final List<String> words = normalized
        .split(' ')
        .where((String item) => item.isNotEmpty)
        .toList(growable: false);

    final List<String> asciiWords = words
        .map((String item) {
          final String cleaned = item.replaceAll(RegExp(r'[^a-z0-9-]'), '');
          return cleaned;
        })
        .where((String item) => item.isNotEmpty)
        .toList(growable: false);

    final String candidate = asciiWords.isEmpty
        ? 'custom-skill-${DateTime.now().millisecondsSinceEpoch}'
        : asciiWords.take(6).join('-');

    if (candidate.length <= 64) {
      return candidate;
    }
    return candidate.substring(0, 64);
  }

  String _formatDateTime(DateTime value) {
    final String m = value.month.toString().padLeft(2, '0');
    final String d = value.day.toString().padLeft(2, '0');
    final String h = value.hour.toString().padLeft(2, '0');
    final String mm = value.minute.toString().padLeft(2, '0');
    return '${value.year}-$m-$d $h:$mm';
  }

  void _showSkillImportMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }
}
