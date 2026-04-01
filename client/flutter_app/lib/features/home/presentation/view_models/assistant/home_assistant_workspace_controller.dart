part of '../../../home_page.dart';

mixin _HomeAssistantWorkspaceController on State<HomePage>, _HomeStateStore {
  static const String _assistantConfigFolderKey = 'assistant_config';
  static const String _assistantSystemConfigFolderKey = 'system_config';
  static const String _assistantConversationFolderKey =
      'assistant_conversation';
  static const String _assistantModelFolderKey = 'model_data';
  static const String _assistantTaskFolderKey = 'task_data';
  static const String _assistantTaskExecutionFolderKey = 'task_execution_data';
  static const String _assistantSkillFolderKey = 'skill_data';
  static const String _assistantProjectsRootFolderKey = 'projects_root';
  static const String _assistantProjectsCodeFolderKey = 'projects_code';
  static const String _assistantProjectsNovelFolderKey = 'projects_novel';
  static const String _assistantProjectsImageFolderKey = 'projects_image';
  static const String _assistantProjectsOtherFolderKey = 'projects_other';
  static const String _assistantArchiveFolderKey = 'archive';
  static const String _assistantTmpFolderKey = 'tmp';

  static const String _assistantProfileFileName = 'profile.json';
  static const String _assistantMessagesFileName = 'messages.json';
  static const String _assistantModelChannelsFileName = 'channels.json';
  static const String _assistantTasksFileName = 'tasks.json';
  static const String _assistantTaskExecutionsFileName = 'executions.json';
  static const String _assistantSkillsFileName = 'skills.json';

  static const Map<String, List<String>> _assistantFolderSegments =
      <String, List<String>>{
    _assistantConfigFolderKey: <String>['config', 'assistant'],
    _assistantSystemConfigFolderKey: <String>['config', 'system'],
    _assistantConversationFolderKey: <String>['conversations', 'assistant'],
    _assistantModelFolderKey: <String>['config', 'model_data'],
    _assistantTaskFolderKey: <String>['config', 'task_data'],
    _assistantTaskExecutionFolderKey: <String>['executions', 'task_runs'],
    _assistantSkillFolderKey: <String>['skills', 'installed'],
    _assistantProjectsRootFolderKey: <String>['projects'],
    _assistantProjectsCodeFolderKey: <String>['projects', 'code'],
    _assistantProjectsNovelFolderKey: <String>['projects', 'novel'],
    _assistantProjectsImageFolderKey: <String>['projects', 'image'],
    _assistantProjectsOtherFolderKey: <String>['projects', 'other'],
    _assistantArchiveFolderKey: <String>['archive'],
    _assistantTmpFolderKey: <String>['tmp'],
  };

  static const List<String> _assistantWritableFolderKeys = <String>[
    _assistantConfigFolderKey,
    _assistantSystemConfigFolderKey,
    _assistantConversationFolderKey,
    _assistantModelFolderKey,
    _assistantTaskFolderKey,
    _assistantTaskExecutionFolderKey,
    _assistantSkillFolderKey,
    _assistantProjectsRootFolderKey,
    _assistantProjectsCodeFolderKey,
    _assistantProjectsNovelFolderKey,
    _assistantProjectsImageFolderKey,
    _assistantProjectsOtherFolderKey,
    _assistantArchiveFolderKey,
    _assistantTmpFolderKey,
  ];

  Future<Directory> _assistantWorkspaceRootDir() async {
    return AppDataHome.resolveRootDirectory();
  }

  Future<Map<String, String>> _ensureAssistantWritableDirectories() async {
    final Directory root = await _assistantWorkspaceRootDir();
    final Map<String, String> resolved = <String, String>{};
    for (final String folderKey in _assistantWritableFolderKeys) {
      final List<String> segments =
          _assistantFolderSegments[folderKey] ?? const <String>[];
      final Directory dir = await AppDataHome.ensureDirectory(segments);
      resolved[folderKey] = dir.path;
    }
    await _migrateLegacyAssistantWorkspace(root, resolved);
    _assistantWritableDirs = Map<String, String>.unmodifiable(resolved);
    _assistantWorkspaceRootPath = root.path;
    return _assistantWritableDirs;
  }

  Future<void> _ensureUnifiedDataHomeLayout() async {
    await AppDataHome.ensureStandardLayout();
    await _ensureAssistantWritableDirectories();
  }

  Future<void> _migrateLegacyAssistantWorkspace(
    Directory root,
    Map<String, String> resolved,
  ) async {
    final Directory legacyRoot = Directory(
      '${root.path}${Platform.pathSeparator}assistant_workspace',
    );
    if (!await legacyRoot.exists()) {
      return;
    }

    final Map<String, String> legacyFolders = <String, String>{
      _assistantConfigFolderKey:
          '${legacyRoot.path}${Platform.pathSeparator}assistant_config',
      _assistantModelFolderKey:
          '${legacyRoot.path}${Platform.pathSeparator}model_data',
      _assistantTaskFolderKey:
          '${legacyRoot.path}${Platform.pathSeparator}task_data',
      _assistantTaskExecutionFolderKey:
          '${legacyRoot.path}${Platform.pathSeparator}task_execution_data',
      _assistantSkillFolderKey:
          '${legacyRoot.path}${Platform.pathSeparator}skill_data',
    };

    final String? configTarget = resolved[_assistantConfigFolderKey];
    final String? conversationTarget =
        resolved[_assistantConversationFolderKey];
    if (configTarget != null) {
      await _copyLegacyFileIfTargetMissing(
        source: File(
          '${legacyFolders[_assistantConfigFolderKey]}${Platform.pathSeparator}$_assistantProfileFileName',
        ),
        target: File(
          '$configTarget${Platform.pathSeparator}$_assistantProfileFileName',
        ),
      );
    }
    if (conversationTarget != null) {
      await _copyLegacyFileIfTargetMissing(
        source: File(
          '${legacyFolders[_assistantConfigFolderKey]}${Platform.pathSeparator}$_assistantMessagesFileName',
        ),
        target: File(
          '$conversationTarget${Platform.pathSeparator}$_assistantMessagesFileName',
        ),
      );
    }

    final Map<String, String> legacyFileNames = <String, String>{
      _assistantModelFolderKey: _assistantModelChannelsFileName,
      _assistantTaskFolderKey: _assistantTasksFileName,
      _assistantTaskExecutionFolderKey: _assistantTaskExecutionsFileName,
      _assistantSkillFolderKey: _assistantSkillsFileName,
    };

    for (final String folderKey in legacyFileNames.keys) {
      final String? sourceFolder = legacyFolders[folderKey];
      final String? targetFolder = resolved[folderKey];
      if (sourceFolder == null || targetFolder == null) {
        continue;
      }
      final String fileName = legacyFileNames[folderKey]!;
      await _copyLegacyFileIfTargetMissing(
        source: File('$sourceFolder${Platform.pathSeparator}$fileName'),
        target: File('$targetFolder${Platform.pathSeparator}$fileName'),
      );
    }
  }

  Future<void> _copyLegacyFileIfTargetMissing({
    required File source,
    required File target,
  }) async {
    if (!await source.exists() || await target.exists()) {
      return;
    }
    await source.copy(target.path);
    logInfo(
      'Migrated legacy assistant data file: ${source.path} -> ${target.path}',
      scope: 'storage.migration',
    );
  }

  Future<File> _assistantDataFile(String folderKey, String fileName) async {
    final Map<String, String> dirs = _assistantWritableDirs.isEmpty
        ? await _ensureAssistantWritableDirectories()
        : _assistantWritableDirs;
    final String? folderPath = dirs[folderKey];
    if (folderPath == null || folderPath.trim().isEmpty) {
      throw StateError('Assistant folder is not configured: $folderKey');
    }
    return File('$folderPath${Platform.pathSeparator}$fileName');
  }

  Future<dynamic> _readAssistantWorkspaceJson(
    String folderKey,
    String fileName,
  ) async {
    try {
      final File target = await _assistantDataFile(folderKey, fileName);
      if (!await target.exists()) {
        return null;
      }
      final String raw = await target.readAsString();
      if (raw.trim().isEmpty) {
        return null;
      }
      return jsonDecode(raw);
    } catch (_) {
      return null;
    }
  }

  Future<void> _writeAssistantWorkspaceJson(
    String folderKey,
    String fileName,
    Object payload,
  ) async {
    final File target = await _assistantDataFile(folderKey, fileName);
    final File tmp = File('${target.path}.tmp');
    await tmp.writeAsString(jsonEncode(payload), flush: true);
    if (await target.exists()) {
      await target.delete();
    }
    await tmp.rename(target.path);
  }

  Future<void> _syncAssistantModelDataSnapshot() async {
    final List<Map<String, dynamic>> channels = _modelChannels
        .map((_ModelChannel channel) => channel.toJson())
        .toList(growable: false);
    await _writeAssistantWorkspaceJson(
      _assistantModelFolderKey,
      _assistantModelChannelsFileName,
      <String, dynamic>{
        'schema_version': '1.0.0',
        'updated_at': DateTime.now().toIso8601String(),
        'count': channels.length,
        'channels': channels,
      },
    );
  }

  Future<void> _syncAssistantTaskDataSnapshot() async {
    final List<Map<String, dynamic>> tasks = _taskItems
        .map(
          (_TaskItem task) => <String, dynamic>{
            'id': task.id,
            'name': task.name,
            'vendor': task.vendor,
            'model': task.model,
            'checklist': task.checklist,
            'description': task.description,
            'runAt': task.runAt,
            'status': task.status,
            'colorValue': task.colorValue,
          },
        )
        .toList(growable: false);

    await _writeAssistantWorkspaceJson(
      _assistantTaskFolderKey,
      _assistantTasksFileName,
      <String, dynamic>{
        'schema_version': '1.0.0',
        'updated_at': DateTime.now().toIso8601String(),
        'count': tasks.length,
        'tasks': tasks,
      },
    );
  }

  Future<void> _syncAssistantTaskExecutionDataSnapshot() async {
    final List<Map<String, dynamic>> executions = _sessionItems
        .map(
          (_MockSession session) => <String, dynamic>{
            'sessionId': session.id,
            'sessionTitle': session.title,
            'updatedAt': DateTime.now().toIso8601String(),
            'thoughtSteps': session.thoughtSteps
                .map((_ThoughtStep step) => step.toJson())
                .toList(growable: false),
          },
        )
        .toList(growable: false);

    await _writeAssistantWorkspaceJson(
      _assistantTaskExecutionFolderKey,
      _assistantTaskExecutionsFileName,
      <String, dynamic>{
        'schema_version': '1.0.0',
        'updated_at': DateTime.now().toIso8601String(),
        'session_count': executions.length,
        'executions': executions,
      },
    );
  }

  Future<void> _syncAssistantSkillDataSnapshot() async {
    final List<Map<String, dynamic>> skills = _skillItems
        .map(
          (_SkillItem skill) => <String, dynamic>{
            'name': skill.name,
            'description': skill.description,
            'source': skill.source.name,
            'updatedAt': skill.updatedAt.toIso8601String(),
            'hasScripts': skill.hasScripts,
            'hasReferences': skill.hasReferences,
            'hasAssets': skill.hasAssets,
            'installedPath': skill.installedPath,
          },
        )
        .toList(growable: false);

    await _writeAssistantWorkspaceJson(
      _assistantSkillFolderKey,
      _assistantSkillsFileName,
      <String, dynamic>{
        'schema_version': '1.0.0',
        'updated_at': DateTime.now().toIso8601String(),
        'count': skills.length,
        'skills': skills,
      },
    );
  }

  Future<void> _syncAllAssistantWorkspaceSnapshots() async {
    await _ensureUnifiedDataHomeLayout();
    await _syncAssistantModelDataSnapshot();
    await _syncAssistantTaskDataSnapshot();
    await _syncAssistantTaskExecutionDataSnapshot();
    await _syncAssistantSkillDataSnapshot();
  }

  String _assistantWritablePathsPrompt() {
    if (_assistantWritableDirs.isEmpty) {
      return 'No writable folder available.';
    }

    final List<String> lines = <String>[];
    if (_assistantWorkspaceRootPath.trim().isNotEmpty) {
      lines.add('- workspace_root: $_assistantWorkspaceRootPath');
    }

    for (final String key in _assistantWritableFolderKeys) {
      final String? path = _assistantWritableDirs[key];
      if (path == null || path.trim().isEmpty) {
        continue;
      }
      lines.add('- $key: $path');
    }

    if (lines.isEmpty) {
      return 'No writable folder available.';
    }

    return lines.join('\n');
  }

  String? _assistantFolderPath(String folderKey) {
    final String? path = _assistantWritableDirs[folderKey];
    if (path == null || path.trim().isEmpty) {
      return null;
    }
    return path;
  }

  bool _assistantIsSafeFileName(String fileName) {
    final String name = fileName.trim();
    if (name.isEmpty) return false;
    if (name.contains('..')) return false;
    if (name.contains('/') || name.contains('\\')) return false;
    return true;
  }

  Future<File> _assistantFileInFolder(String folderKey, String fileName) async {
    await _ensureAssistantWritableDirectories();
    if (!_assistantIsSafeFileName(fileName)) {
      throw StateError('Invalid file name: $fileName');
    }

    final String? folderPath = _assistantFolderPath(folderKey);
    if (folderPath == null) {
      throw StateError('Assistant folder is not configured: $folderKey');
    }

    return File('$folderPath${Platform.pathSeparator}$fileName');
  }
}
