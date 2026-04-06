part of '../../../home_page.dart';

extension _HomeSkillsSection on _HomePageState {
  Widget _buildSkillPage(HomeThemeStyle theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            _buildSkillTab(theme, 0, '\u6280\u80fd\u5e93'),
            _buildSkillTab(theme, 1, '\u5bfc\u5165'),
            _buildSkillTab(theme, 2, '\u53ef\u89c6\u5316\u5236\u4f5c'),
          ],
        ),
        const SizedBox(height: 16),
        Expanded(
          child: IndexedStack(
            index: _skillTabIndex,
            children: <Widget>[
              _buildSkillLibrary(theme),
              _buildSkillImport(theme),
              _buildSkillCreator(theme),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSkillTab(HomeThemeStyle theme, int index, String label) {
    final bool selected = _skillTabIndex == index;
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: () => setState(() => _skillTabIndex = index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? theme.selectedBg : theme.popupBg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected
                ? theme.accentColor.withValues(alpha: 0.4)
                : theme.panelEdge,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? theme.textMain : theme.textSub,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildSkillLibrary(HomeThemeStyle theme) {
    if (_skillItems.isEmpty) {
      return Center(
        child: Text(
          '\u6682\u65e0\u6280\u80fd\uff0c\u8bf7\u5148\u5bfc\u5165',
          style: TextStyle(color: theme.textSub),
        ),
      );
    }
    return ListView.separated(
      itemCount: _skillItems.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (BuildContext context, int index) {
        final _SkillItem item = _skillItems[index];
        final bool editable = item.installedPath.trim().isNotEmpty;
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: theme.popupBg,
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
                      item.name,
                      style: TextStyle(
                        color: theme.textMain,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: theme.selectedBg,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: theme.panelEdge),
                    ),
                    child: Text(
                      item.sourceLabel,
                      style: TextStyle(color: theme.textSub, fontSize: 12),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(item.description, style: TextStyle(color: theme.textSub)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: <Widget>[
                  TextButton.icon(
                    onPressed: editable ? () => _openSkillEditor(item) : null,
                    icon: const Icon(Icons.edit_rounded, size: 15),
                    label: Text(editable
                        ? '\u7f16\u8f91\u6280\u80fd'
                        : '\u672a\u5b89\u88c5\uff0c\u65e0\u6cd5\u7f16\u8f91'),
                    style: TextButton.styleFrom(
                      foregroundColor: theme.textSub,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                  ),
                  TextButton.icon(
                    onPressed:
                        editable ? () => _deleteSkillItem(theme, item) : null,
                    icon: const Icon(Icons.delete_outline_rounded, size: 15),
                    label: const Text('\u5220\u9664'),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFFE27783),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: <Widget>[
                  Text(
                    '\u66f4\u65b0\u4e8e ${_formatDateTime(item.updatedAt)}',
                    style: TextStyle(
                      color: theme.textSub.withValues(alpha: 0.9),
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    'scripts:${item.hasScripts ? 'Y' : 'N'} references:${item.hasReferences ? 'Y' : 'N'} assets:${item.hasAssets ? 'Y' : 'N'}',
                    style: TextStyle(
                      color: theme.textSub.withValues(alpha: 0.9),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSkillImport(HomeThemeStyle theme) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            '\u5bfc\u5165\u6807\u51c6 Skill\uff08zip\uff09',
            style: TextStyle(
              color: theme.textMain,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '\u8981\u6c42\u5305\u542b SKILL.md\uff0c\u652f\u6301 scripts/references/assets \u76ee\u5f55\u3002',
            style: TextStyle(color: theme.textSub),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed:
                _importingSkill ? null : () => _pickAndPreviewSkill(theme),
            icon: _importingSkill
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.upload_file_rounded, size: 18),
            label: Text(
              _importingSkill
                  ? '\u89e3\u6790\u4e2d...'
                  : '\u9009\u62e9 zip \u5e76\u9884\u89c8',
            ),
          ),
          const SizedBox(height: 14),
          if (_lastSkillPreview != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.popupBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: theme.panelEdge),
              ),
              child: _buildSkillPreview(theme, _lastSkillPreview!),
            ),
        ],
      ),
    );
  }

  Widget _buildSkillCreator(HomeThemeStyle theme) {
    final InputDecoration decoration = InputDecoration(
      filled: true,
      fillColor: theme.panelColor,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: theme.panelEdge),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: theme.accentColor),
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: theme.panelEdge),
      ),
      labelStyle: TextStyle(color: theme.textSub),
      hintStyle: TextStyle(color: theme.textSub.withValues(alpha: 0.8)),
    );

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            '\u901a\u8fc7\u63cf\u8ff0\u751f\u6210 Skill',
            style: TextStyle(
              color: theme.textMain,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '\u5148\u8f93\u5165\u4e00\u53e5\u8bdd\u9700\u6c42\uff0c\u70b9\u51fb\u201c\u751f\u6210\u8349\u7a3f\u201d\uff0c\u7136\u540e\u518d\u7f16\u8f91\u5e76\u4fdd\u5b58\u3002',
            style: TextStyle(color: theme.textSub),
          ),
          if (_editingSkillOriginalName.isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: theme.selectedBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: theme.panelEdge),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      '\u6b63\u5728\u7f16\u8f91\u6280\u80fd\uff1a\uff08\u4fdd\u5b58\u540e\u70ed\u66f4\u65b0\uff09',
                      style: TextStyle(color: theme.textMain, fontSize: 12),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _editingSkillOriginalName = '';
                        _skillDraftSource = _SkillSource.visual;
                      });
                    },
                    child: const Text('\u9000\u51fa\u7f16\u8f91'),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _skillPromptController,
            minLines: 2,
            maxLines: 4,
            style: TextStyle(color: theme.textMain),
            decoration: decoration.copyWith(
              labelText: '\u7528\u6237\u63cf\u8ff0',
              hintText:
                  '\u4f8b\uff1a\u6839\u636e\u4ea7\u54c1\u9700\u6c42\u6587\u6863\u751f\u6210\u6d4b\u8bd5\u7528\u4f8b\u5217\u8868',
            ),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: _creatingSkillDraft ? null : _generateSkillDraft,
            icon: _creatingSkillDraft
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.auto_awesome_rounded, size: 18),
            label: Text(
              _creatingSkillDraft
                  ? '\u751f\u6210\u4e2d...'
                  : '\u751f\u6210\u8349\u7a3f',
            ),
          ),
          if (_skillAnalysisSummary.isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.popupBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: theme.panelEdge),
              ),
              child: Text(
                _skillAnalysisSummary,
                style: TextStyle(color: theme.textSub, height: 1.45),
              ),
            ),
          ],
          if (_skillPreviewMarkdown.isNotEmpty) ...<Widget>[
            const SizedBox(height: 18),
            LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final bool isCompactHeader = constraints.maxWidth < 640;
                final Widget title = Text(
                  '\u8349\u7a3f\u7f16\u8f91',
                  style: TextStyle(
                    color: theme.textMain,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                );
                final Widget saveButton = FilledButton(
                  onPressed: _saveVisualSkill,
                  child: const Text('\u4fdd\u5b58\u5230\u6280\u80fd\u5e93'),
                );
                if (isCompactHeader) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      title,
                      const SizedBox(height: 8),
                      SizedBox(width: double.infinity, child: saveButton),
                    ],
                  );
                }
                return Row(
                  children: <Widget>[
                    Expanded(child: title),
                    const SizedBox(width: 10),
                    saveButton,
                  ],
                );
              },
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _skillNameController,
              style: TextStyle(color: theme.textMain),
              decoration: decoration.copyWith(labelText: 'name'),
              onChanged: (_) => _refreshSkillPreview(),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _skillDescriptionController,
              minLines: 2,
              maxLines: 4,
              style: TextStyle(color: theme.textMain),
              decoration: decoration.copyWith(labelText: 'description'),
              onChanged: (_) => _refreshSkillPreview(),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _skillWorkflowController,
              minLines: 6,
              maxLines: 10,
              style: TextStyle(color: theme.textMain),
              decoration: decoration.copyWith(
                labelText:
                    '\u6267\u884c\u6d41\u7a0b\uff08\u6bcf\u884c\u4e00\u6b65\uff09',
              ),
              onChanged: (_) => _refreshSkillPreview(),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: <Widget>[
                _buildResourceSwitch(
                  theme,
                  label: 'scripts/',
                  value: _draftHasScripts,
                  onChanged: (bool value) {
                    setState(() => _draftHasScripts = value);
                    _refreshSkillPreview();
                  },
                ),
                _buildResourceSwitch(
                  theme,
                  label: 'references/',
                  value: _draftHasReferences,
                  onChanged: (bool value) {
                    setState(() => _draftHasReferences = value);
                    _refreshSkillPreview();
                  },
                ),
                _buildResourceSwitch(
                  theme,
                  label: 'assets/',
                  value: _draftHasAssets,
                  onChanged: (bool value) {
                    setState(() => _draftHasAssets = value);
                    _refreshSkillPreview();
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '\u6587\u4ef6\u9884\u89c8\u4e0e\u7f16\u8f91',
              style:
                  TextStyle(color: theme.textMain, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _draftFiles
                  .map(
                    (_SkillDraftFile file) => ChoiceChip(
                      selected: _selectedDraftFilePath == file.path,
                      label: Text(file.path),
                      onSelected: (_) => _selectDraftFile(file.path),
                    ),
                  )
                  .toList(growable: false),
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.panelColor,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: theme.panelEdge),
              ),
              child: TextField(
                controller: _draftFileContentController,
                minLines: 10,
                maxLines: 22,
                style: TextStyle(
                  color: theme.textSub,
                  fontFamily: 'monospace',
                  height: 1.45,
                ),
                decoration: const InputDecoration.collapsed(hintText: ''),
                onChanged: _updateSelectedDraftFileContent,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildResourceSwitch(
    HomeThemeStyle theme, {
    required String label,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Switch(value: value, onChanged: onChanged),
        Text(label, style: TextStyle(color: theme.textSub)),
      ],
    );
  }

  Widget _buildSkillPreview(HomeThemeStyle theme, _SkillImportPreview preview) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          '\u6587\u4ef6: ${preview.fileName}',
          style: TextStyle(color: theme.textSub),
        ),
        const SizedBox(height: 6),
        Text(
          'name: ${preview.name}',
          style: TextStyle(color: theme.textMain, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 2),
        Text(
          'description: ${preview.description}',
          style: TextStyle(color: theme.textSub),
        ),
        const SizedBox(height: 6),
        Text(
          '\u7ed3\u6784: scripts ${preview.hasScripts ? 'Y' : 'N'} / references ${preview.hasReferences ? 'Y' : 'N'} / assets ${preview.hasAssets ? 'Y' : 'N'}',
          style: TextStyle(color: theme.textSub),
        ),
        const SizedBox(height: 8),
        if (preview.issues.isNotEmpty)
          ...preview.issues.map(
            (_SkillImportIssue issue) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                '${issue.isError ? '\u9519\u8bef' : '\u63d0\u793a'}: ${issue.message}',
                style: TextStyle(
                  color:
                      issue.isError ? const Color(0xFFE27783) : theme.textSub,
                  fontSize: 12,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _pickAndPreviewSkill(HomeThemeStyle theme) async {
    setState(() => _importingSkill = true);
    try {
      final FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: <String>['zip'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) {
        return;
      }
      final PlatformFile picked = result.files.first;
      final List<int>? bytes = picked.bytes ??
          (picked.path == null ? null : await File(picked.path!).readAsBytes());
      if (bytes == null) {
        _showSkillImportMessage('\u8bfb\u53d6\u6587\u4ef6\u5931\u8d25');
        return;
      }

      final _SkillImportPreview preview = _buildSkillImportPreview(
        fileName: picked.name,
        bytes: bytes,
      );
      if (!mounted) return;
      setState(() => _lastSkillPreview = preview);
      await _showSkillImportConfirmDialog(theme, preview, bytes);
    } catch (_) {
      _showSkillImportMessage(
          '\u89e3\u6790\u5931\u8d25\uff0c\u8bf7\u786e\u8ba4 zip \u7ed3\u6784');
    } finally {
      if (mounted) {
        setState(() => _importingSkill = false);
      }
    }
  }

  _SkillImportPreview _buildSkillImportPreview({
    required String fileName,
    required List<int> bytes,
  }) {
    final List<_SkillImportIssue> issues = <_SkillImportIssue>[];
    final Archive archive = ZipDecoder().decodeBytes(bytes);

    ArchiveFile? skillFile;
    bool hasScripts = false;
    bool hasReferences = false;
    bool hasAssets = false;

    for (final ArchiveFile file in archive) {
      final String path = file.name.replaceAll('\\', '/');
      if (path.endsWith('/SKILL.md') || path == 'SKILL.md') {
        skillFile = file;
      }
      if (path.contains('/scripts/') || path.startsWith('scripts/')) {
        hasScripts = true;
      }
      if (path.contains('/references/') || path.startsWith('references/')) {
        hasReferences = true;
      }
      if (path.contains('/assets/') || path.startsWith('assets/')) {
        hasAssets = true;
      }
    }

    String skillName = '';
    String skillDescription = '';

    if (skillFile == null) {
      issues.add(const _SkillImportIssue(message: '\u7f3a\u5c11 SKILL.md'));
    } else {
      final String raw =
          utf8.decode(skillFile.content as List<int>, allowMalformed: true);
      final Map<String, String> frontmatter = _parseFrontmatter(raw);
      skillName = frontmatter['name']?.trim() ?? '';
      skillDescription = frontmatter['description']?.trim() ?? '';
      final RegExp namePattern = RegExp(r'^[a-z0-9-]{1,64}$');
      if (skillName.isEmpty) {
        issues.add(
            const _SkillImportIssue(message: 'frontmatter \u7f3a\u5c11 name'));
      } else if (!namePattern.hasMatch(skillName)) {
        issues.add(
          const _SkillImportIssue(
            message:
                'name \u53ea\u80fd\u542b\u5c0f\u5199\u5b57\u6bcd/\u6570\u5b57/\u8fde\u5b57\u7b26\uff0c\u4e14\u957f\u5ea6 <=64',
          ),
        );
      }
      if (skillDescription.isEmpty) {
        issues.add(
          const _SkillImportIssue(
              message: 'frontmatter \u7f3a\u5c11 description'),
        );
      }
    }

    return _SkillImportPreview(
      fileName: fileName,
      name: skillName.isEmpty ? '-' : skillName,
      description: skillDescription.isEmpty ? '-' : skillDescription,
      hasScripts: hasScripts,
      hasReferences: hasReferences,
      hasAssets: hasAssets,
      issues: issues,
    );
  }

  Map<String, String> _parseFrontmatter(String text) {
    final Map<String, String> values = <String, String>{};
    if (!text.startsWith('---')) return values;
    final int second = text.indexOf('\n---', 3);
    if (second < 0) return values;
    final String body = text.substring(3, second).trim();
    final List<String> lines = body.split(RegExp(r'\r?\n'));
    for (final String line in lines) {
      final int idx = line.indexOf(':');
      if (idx <= 0) continue;
      final String key = line.substring(0, idx).trim();
      final String value = line.substring(idx + 1).trim();
      values[key] = value;
    }
    return values;
  }

  void _refreshSkillPreview() {
    final List<String> steps = _skillWorkflowController.text
        .split(RegExp(r'\r?\n'))
        .map((String e) => e.trim())
        .where((String e) => e.isNotEmpty)
        .toList(growable: false);

    final StringBuffer body = StringBuffer();
    body.writeln('---');
    body.writeln('name: ${_skillNameController.text.trim()}');
    body.writeln('description: ${_skillDescriptionController.text.trim()}');
    body.writeln('---');
    body.writeln();
    body.writeln('# Workflow');
    for (int i = 0; i < steps.length; i++) {
      body.writeln('${i + 1}. ${steps[i]}');
    }
    body.writeln();
    body.writeln('# Resources');
    body.writeln('- scripts/: ${_draftHasScripts ? 'enabled' : 'disabled'}');
    body.writeln(
        '- references/: ${_draftHasReferences ? 'enabled' : 'disabled'}');
    body.writeln('- assets/: ${_draftHasAssets ? 'enabled' : 'disabled'}');

    _skillPreviewMarkdown = body.toString().trimRight();
    _upsertDraftFile('SKILL.md', _skillPreviewMarkdown);

    if (!_draftHasScripts) {
      _draftFiles
          .removeWhere((_SkillDraftFile f) => f.path.startsWith('scripts/'));
    } else if (!_hasDraftFileUnderPrefix('scripts/')) {
      _upsertDraftFile(
        'scripts/workflow.md',
        '''
<!--
中文注释：
- 文件用途：定义技能执行脚本流程与任务拆分方式。
- 输入与约束：说明输入参数来源、格式约束、前置条件。
- 输出与验收标准：说明输出结果格式、落盘路径、校验规则。
- 关键步骤与失败回退：说明执行顺序、异常处理与降级方案。
-->

# 执行脚本说明

1. 步骤一：待补充。
2. 步骤二：待补充。
3. 步骤三：待补充。
''',
      );
    }
    if (!_draftHasReferences) {
      _draftFiles
          .removeWhere((_SkillDraftFile f) => f.path.startsWith('references/'));
    } else if (!_hasDraftFileUnderPrefix('references/')) {
      _upsertDraftFile(
        'references/notes.md',
        '''
<!--
中文注释：
- 文件用途：沉淀领域知识、规范约束、术语定义。
- 输入与约束：记录信息来源、版本、可信度与适用范围。
- 输出与验收标准：要求引用可追踪、可复核、可更新。
- 关键步骤与失败回退：信息冲突时给出取舍规则与回退策略。
-->

# 参考资料与约束

- 资料来源：待补充。
- 关键约束：待补充。
- 术语定义：待补充。
''',
      );
    }
    if (!_draftHasAssets) {
      _draftFiles
          .removeWhere((_SkillDraftFile f) => f.path.startsWith('assets/'));
    } else if (!_hasDraftFileUnderPrefix('assets/')) {
      _upsertDraftFile(
        'assets/template.md',
        '''
<!--
中文注释：
- 文件用途：存放可复用模板、提示词片段或标准输出样板。
- 输入与约束：说明模板变量、默认值与可选参数。
- 输出与验收标准：说明模板渲染后的结构与质量要求。
- 关键步骤与失败回退：缺失变量时的默认行为与错误处理。
-->

# 模板资产

- 模板名称：待补充。
- 变量说明：待补充。
- 示例输出：待补充。
''',
      );
    }

    if (_selectedDraftFilePath.isEmpty ||
        !_draftFiles
            .any((_SkillDraftFile f) => f.path == _selectedDraftFilePath)) {
      _selectedDraftFilePath = _draftFiles.first.path;
    }

    _selectDraftFile(_selectedDraftFilePath);
    setState(() {});
  }

  void _upsertDraftFile(String path, String content) {
    final int index =
        _draftFiles.indexWhere((_SkillDraftFile f) => f.path == path);
    if (index < 0) {
      _draftFiles.add(_SkillDraftFile(path: path, content: content));
      return;
    }
    _draftFiles[index] = _draftFiles[index].copyWith(content: content);
  }

  bool _hasDraftFileUnderPrefix(String prefix) {
    return _draftFiles.any((_SkillDraftFile file) => file.path.startsWith(prefix));
  }

  void _selectDraftFile(String path) {
    final int index =
        _draftFiles.indexWhere((_SkillDraftFile f) => f.path == path);
    if (index < 0) return;
    setState(() {
      _selectedDraftFilePath = path;
      _updatingDraftFileContent = true;
      _draftFileContentController.text = _draftFiles[index].content;
      _updatingDraftFileContent = false;
    });
  }

  void _updateSelectedDraftFileContent(String value) {
    if (_updatingDraftFileContent || _selectedDraftFilePath.isEmpty) return;
    final int index = _draftFiles.indexWhere(
      (_SkillDraftFile f) => f.path == _selectedDraftFilePath,
    );
    if (index < 0) return;
    _draftFiles[index] = _draftFiles[index].copyWith(content: value);
    if (_selectedDraftFilePath == 'SKILL.md') {
      _skillPreviewMarkdown = value;
    }
  }
}
