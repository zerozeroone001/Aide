part of '../../../home_page.dart';

class _SkillDraftAiResult {
  const _SkillDraftAiResult({
    required this.name,
    required this.description,
    required this.analysisSummary,
    required this.workflowSteps,
    required this.hasScripts,
    required this.hasReferences,
    required this.hasAssets,
    required this.files,
  });

  final String name;
  final String description;
  final String analysisSummary;
  final List<String> workflowSteps;
  final bool hasScripts;
  final bool hasReferences;
  final bool hasAssets;
  final List<_SkillDraftFile> files;
}

extension _HomeSkillsAiDraft on _HomePageState {
  Future<void> _generateSkillDraft() async {
    if (_creatingSkillDraft) return;
    final String prompt = _skillPromptController.text.trim();
    if (prompt.isEmpty) {
      _showSkillImportMessage('Please enter a requirement description first.');
      return;
    }

    setState(() {
      _creatingSkillDraft = true;
    });

    try {
      final _SkillDraftAiResult draft = await _generateSkillDraftByAi(prompt);
      if (!mounted) return;
      _applySkillDraftResult(
        draft: draft,
      );
    } catch (error) {
      if (!mounted) return;
      _applySkillDraftFallback(prompt);
      _showSkillImportMessage(
        'AI draft failed, fallback template applied: ${_formatAssistantError(error)}',
      );
    } finally {
      if (mounted) {
        setState(() {
          _creatingSkillDraft = false;
        });
      }
    }
  }

  Future<_SkillDraftAiResult> _generateSkillDraftByAi(String prompt) async {
    final String preferredChannelId =
        _normalizeAssistantChannel(_assistantChannelId);
    String preferredModel = _normalizeAssistantModelChoice(_assistantModel);
    if (preferredModel.isEmpty) {
      preferredModel = _currentAiConfig.model.trim();
    }
    if (preferredModel.isEmpty) {
      preferredModel = 'assistant';
    }

    List<_AssistantModelAttempt> attempts = await _assistantBuildModelAttempts(
      preferredChannelId: preferredChannelId,
      preferredModel: preferredModel,
    );
    if (attempts.isEmpty) {
      attempts = <_AssistantModelAttempt>[
        _AssistantModelAttempt(
          channel: null,
          model: preferredModel,
          apiKey: null,
          config: _currentAiConfig.copyWith(model: preferredModel),
        ),
      ];
    }

    final List<AiChatMessage> messages = <AiChatMessage>[
      AiChatMessage(
        role: 'system',
        content: _skillDraftSystemPrompt(),
      ),
      AiChatMessage(
        role: 'user',
        content: prompt,
      ),
    ];

    Object? lastError;
    for (int i = 0; i < attempts.length; i += 1) {
      final _AssistantModelAttempt attempt = attempts[i];
      try {
        final AiChatResponse response = await _aiGatewayService.chat(
          config: attempt.config,
          apiKeyOverride: attempt.apiKey,
          request: AiChatRequest(
            model: attempt.model,
            messages: messages,
            temperature: 0.2,
            maxTokens: 2200,
          ),
        );
        final _SkillDraftAiResult? parsed = _parseSkillDraftAiResult(
          rawText: response.text,
          prompt: prompt,
        );
        if (parsed == null) {
          throw StateError('AI output is not valid draft JSON.');
        }

        if (attempt.channel != null) {
          _assistantChannelId = attempt.channel!.id;
        }
        _assistantModel = attempt.model;
        return parsed;
      } catch (error) {
        lastError = error;
        final bool canRetryOnFormatError =
            error is StateError && i < attempts.length - 1;
        final bool canTryNext =
            (_isChannelFailoverError(error) || canRetryOnFormatError) &&
            i < attempts.length - 1;
        if (!canTryNext) {
          rethrow;
        }
      }
    }

    throw lastError ?? StateError('No model could generate draft output.');
  }

  String _skillDraftSystemPrompt() {
    final String installed = _skillItems.isEmpty
        ? '- none'
        : _skillItems
            .take(40)
            .map((_SkillItem item) => '- ${item.name}: ${item.description}')
            .join('\n');
    return '''
You generate a Codex skill draft from user requirements.
Return ONLY JSON (no markdown, no comments) with this schema:
{
  "name": "kebab-case-name",
  "description": "short description",
  "analysis_summary": "what you inferred",
  "workflow_steps": ["step 1", "step 2"],
  "resources": { "scripts": true, "references": true, "assets": false },
  "files": [
    { "path": "scripts/main.md", "content": "..." },
    { "path": "references/notes.md", "content": "..." }
  ]
}
Rules:
1) name must match ^[a-z0-9-]{1,64}\$
2) workflow_steps must include at least 3 concrete steps
3) files paths must be relative and must not contain '..'
4) do not include binary content
5) do not include skill.meta.json
6) all natural language fields must be Simplified Chinese
7) each file content must contain detailed Chinese comments, at least covering:
   - 文件用途
   - 输入与约束
   - 输出与验收标准
   - 关键步骤与失败回退
   For Markdown files, comments can use HTML comments.
Installed skills (avoid exact name collision):
$installed
''';
  }

  _SkillDraftAiResult? _parseSkillDraftAiResult({
    required String rawText,
    required String prompt,
  }) {
    final String jsonPayload = _extractJsonPayload(rawText).trim();
    if (jsonPayload.isEmpty) return null;

    dynamic decoded;
    try {
      decoded = jsonDecode(jsonPayload);
    } catch (_) {
      return null;
    }
    if (decoded is! Map<dynamic, dynamic>) return null;

    final Map<String, dynamic> map = decoded.map(
      (dynamic key, dynamic value) => MapEntry<String, dynamic>(
        key.toString(),
        value,
      ),
    );

    final String rawName = map['name']?.toString().trim() ?? '';
    final String name = _slugifySkillName(rawName.isEmpty ? prompt : rawName);
    final String description = (map['description']?.toString().trim().isNotEmpty ?? false)
        ? map['description'].toString().trim()
        : 'Skill draft generated from AI requirement analysis.';

    final List<String> workflowSteps = _normalizeWorkflowSteps(
      _readStringList(map['workflow_steps']),
      fallbackPrompt: prompt,
    );
    if (workflowSteps.isEmpty) {
      return null;
    }

    final Map<String, dynamic> resources =
        _readObjectMap(map['resources'] ?? const <String, dynamic>{});
    bool hasScripts = _coerceBool(resources['scripts'], defaultValue: true);
    bool hasReferences =
        _coerceBool(resources['references'], defaultValue: true);
    bool hasAssets = _coerceBool(resources['assets'], defaultValue: false);

    final List<_SkillDraftFile> files =
        _ensureDetailedChineseComments(_parseAiDraftFiles(map['files']));
    if (files.any((_SkillDraftFile item) => item.path.startsWith('scripts/'))) {
      hasScripts = true;
    }
    if (files
        .any((_SkillDraftFile item) => item.path.startsWith('references/'))) {
      hasReferences = true;
    }
    if (files.any((_SkillDraftFile item) => item.path.startsWith('assets/'))) {
      hasAssets = true;
    }

    final String summary =
        map['analysis_summary']?.toString().trim().isNotEmpty ?? false
            ? map['analysis_summary'].toString().trim()
            : '需求：$prompt\n已生成 ${workflowSteps.length} 个执行步骤。';

    return _SkillDraftAiResult(
      name: name,
      description: description,
      analysisSummary: summary,
      workflowSteps: workflowSteps,
      hasScripts: hasScripts,
      hasReferences: hasReferences,
      hasAssets: hasAssets,
      files: files,
    );
  }

  Map<String, dynamic> _readObjectMap(dynamic raw) {
    if (raw is! Map<dynamic, dynamic>) return const <String, dynamic>{};
    return raw.map(
      (dynamic key, dynamic value) =>
          MapEntry<String, dynamic>(key.toString(), value),
    );
  }

  List<String> _readStringList(dynamic raw) {
    if (raw is List<dynamic>) {
      return raw
          .map((dynamic item) => item.toString().trim())
          .where((String item) => item.isNotEmpty)
          .toList(growable: false);
    }
    if (raw is String) {
      return raw
          .split(RegExp(r'\r?\n'))
          .map((String item) => item.trim())
          .where((String item) => item.isNotEmpty)
          .toList(growable: false);
    }
    return const <String>[];
  }

  bool _coerceBool(dynamic raw, {required bool defaultValue}) {
    if (raw is bool) return raw;
    if (raw is num) return raw != 0;
    final String text = raw?.toString().trim().toLowerCase() ?? '';
    if (text == 'true' || text == 'yes' || text == '1') return true;
    if (text == 'false' || text == 'no' || text == '0') return false;
    return defaultValue;
  }

  List<_SkillDraftFile> _parseAiDraftFiles(dynamic raw) {
    if (raw is! List<dynamic>) return const <_SkillDraftFile>[];
    final Map<String, _SkillDraftFile> dedup = <String, _SkillDraftFile>{};

    for (final dynamic entry in raw) {
      if (entry is! Map<dynamic, dynamic>) continue;
      final String pathRaw = entry['path']?.toString().trim() ?? '';
      final String content = entry['content']?.toString() ?? '';
      final String path = _normalizeAiDraftPath(pathRaw);
      if (path.isEmpty || !_isAllowedSkillDraftPath(path)) continue;
      dedup[path] = _SkillDraftFile(path: path, content: content);
    }

    final List<_SkillDraftFile> files = dedup.values.toList(growable: false)
      ..sort((_SkillDraftFile a, _SkillDraftFile b) {
        if (a.path == 'SKILL.md') return -1;
        if (b.path == 'SKILL.md') return 1;
        return a.path.compareTo(b.path);
      });
    return files;
  }

  List<_SkillDraftFile> _ensureDetailedChineseComments(
    List<_SkillDraftFile> files,
  ) {
    return files
        .map(
          (_SkillDraftFile file) => file.copyWith(
            content: _ensureDetailedChineseCommentForFile(
              path: file.path,
              content: file.content,
            ),
          ),
        )
        .toList(growable: false);
  }

  String _ensureDetailedChineseCommentForFile({
    required String path,
    required String content,
  }) {
    final String trimmed = content.trimLeft();
    if (trimmed.isEmpty) {
      return _defaultDraftContentWithChineseComment(path);
    }

    final bool hasChineseComment = content.contains('中文注释') ||
        content.contains('文件用途') ||
        content.contains('输入与约束') ||
        content.contains('输出与验收标准');
    if (hasChineseComment) {
      return content;
    }

    final String lower = path.toLowerCase();
    if (path == 'SKILL.md' || lower.endsWith('.md')) {
      return '''
<!--
中文注释：
- 文件用途：说明该文件在技能执行中的职责与边界。
- 输入与约束：列出输入来源、格式要求与前置条件。
- 输出与验收标准：列出输出位置、格式、完整性检查。
- 关键步骤与失败回退：列出主要执行步骤与异常处理策略。
-->

$content
''';
    }
    if (lower.endsWith('.json')) {
      return content;
    }

    final String prefix = _lineCommentPrefixByPath(lower);
    return '''
$prefix 中文注释：文件用途、输入与约束、输出与验收标准、关键步骤与失败回退。
$prefix 文件用途：请在此文件中说明该脚本/配置的职责范围。
$prefix 输入与约束：请补充参数来源、字段类型、边界值与前置条件。
$prefix 输出与验收标准：请补充产物格式、落盘路径与校验规则。
$prefix 关键步骤与失败回退：请补充执行流程与异常处理策略。

$content
''';
  }

  String _defaultDraftContentWithChineseComment(String path) {
    final String lower = path.toLowerCase();
    if (path == 'SKILL.md' || lower.endsWith('.md')) {
      return '''
<!--
中文注释：
- 文件用途：描述技能目标、使用场景和适用边界。
- 输入与约束：说明输入信息、数据格式、前置条件。
- 输出与验收标准：说明输出结构、质量标准、完成定义。
- 关键步骤与失败回退：说明执行流程、重试策略、降级方案。
-->

# 待补充内容

- 请根据需求补充技能文件主体内容。
''';
    }

    if (lower.endsWith('.json')) {
      return '{}';
    }

    final String prefix = _lineCommentPrefixByPath(lower);
    return '''
$prefix 中文注释：该文件为自动生成草稿，请补充完整实现。
$prefix 文件用途：待补充。
$prefix 输入与约束：待补充。
$prefix 输出与验收标准：待补充。
$prefix 关键步骤与失败回退：待补充。
''';
  }

  String _lineCommentPrefixByPath(String lowerPath) {
    if (lowerPath.endsWith('.sql')) {
      return '--';
    }
    if (lowerPath.endsWith('.py') ||
        lowerPath.endsWith('.sh') ||
        lowerPath.endsWith('.bash') ||
        lowerPath.endsWith('.zsh') ||
        lowerPath.endsWith('.yaml') ||
        lowerPath.endsWith('.yml') ||
        lowerPath.endsWith('.toml') ||
        lowerPath.endsWith('.ini') ||
        lowerPath.endsWith('.conf') ||
        lowerPath.endsWith('.env')) {
      return '#';
    }
    return '//';
  }

  String _normalizeAiDraftPath(String raw) {
    final String normalized = _normalizeSkillRelativePath(raw);
    if (normalized.isEmpty) return '';
    if (normalized.contains(':')) return '';
    if (normalized.startsWith('/')) return '';
    if (normalized.toLowerCase() == 'skill.meta.json') return '';
    return normalized;
  }

  bool _isAllowedSkillDraftPath(String path) {
    return path == 'SKILL.md' ||
        path.startsWith('scripts/') ||
        path.startsWith('references/') ||
        path.startsWith('assets/');
  }

  List<String> _normalizeWorkflowSteps(
    List<String> steps, {
    required String fallbackPrompt,
  }) {
    final List<String> normalized = steps
        .map(
          (String item) => item
              .replaceFirst(RegExp(r'^\d+\.\s*'), '')
              .replaceFirst(RegExp(r'^[-*]\s*'), '')
              .trim(),
        )
        .where((String item) => item.isNotEmpty)
        .toList(growable: true);
    final List<String> fallback = _inferResponsibilities(fallbackPrompt);
    for (final String item in fallback) {
      if (normalized.length >= 3) break;
      if (!normalized.contains(item)) {
        normalized.add(item);
      }
    }
    if (normalized.isNotEmpty) return normalized;
    return fallback;
  }

  void _applySkillDraftResult({
    required _SkillDraftAiResult draft,
  }) {
    _skillNameController.text = draft.name;
    _skillDescriptionController.text = draft.description;
    _skillWorkflowController.text = draft.workflowSteps.join('\n');
    _skillDraftSource = _SkillSource.visual;
    _editingSkillOriginalName = '';
    _draftHasScripts = draft.hasScripts;
    _draftHasReferences = draft.hasReferences;
    _draftHasAssets = draft.hasAssets;
    _skillAnalysisSummary = draft.analysisSummary;
    _draftFiles
      ..clear()
      ..addAll(draft.files);

    _refreshSkillPreview();
    _showSkillImportMessage('AI draft generated. You can refine and save it.');
  }

  void _applySkillDraftFallback(String prompt) {
    final List<String> responsibilities = _inferResponsibilities(prompt);
    final List<String> workflow = <String>[
      '明确需求边界与目标产物。',
      ...responsibilities.map((String item) => '执行：$item'),
      '输出可复用结果并完成自检。',
    ];

    _skillNameController.text = _slugifySkillName(prompt);
    _skillDescriptionController.text =
        '基于需求摘要自动生成的回退草稿。';
    _skillWorkflowController.text = workflow.join('\n');
    _skillDraftSource = _SkillSource.visual;
    _editingSkillOriginalName = '';
    _draftHasScripts = true;
    _draftHasReferences = true;
    _draftHasAssets = true;
    _skillAnalysisSummary = [
      '需求：$prompt',
      '回退模式识别职责：',
      ...responsibilities.map((String item) => '- $item'),
    ].join('\n');

    _draftFiles.clear();
    _refreshSkillPreview();
  }

  List<String> _inferResponsibilities(String prompt) {
    final String lower = prompt.toLowerCase();
    if (prompt.contains('\u5c0f\u8bf4') ||
        prompt.contains('\u4f5c\u5bb6') ||
        lower.contains('novel')) {
      return <String>[
        '设计主线、支线与核心冲突。',
        '规划章节结构与叙事节奏。',
        '将写作里程碑拆解为可执行任务。',
        '定义世界观规则、地理与势力关系。',
        '设计人物背景、动机与成长弧线。',
      ];
    }

    return <String>[
      '拆解需求边界并定义验收标准。',
      '制定子任务优先级与依赖关系。',
      '规划交付格式并定义质量校验项。',
    ];
  }
}
