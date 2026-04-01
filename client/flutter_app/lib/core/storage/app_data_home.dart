import 'dart:io';

import 'package:path_provider/path_provider.dart';

class AppDataHome {
  static const String rootFolderName = 'aide';

  static const List<List<String>> _defaultLayout = <List<String>>[
    <String>['config'],
    <String>['config', 'assistant'],
    <String>['config', 'system'],
    <String>['config', 'model_data'],
    <String>['config', 'task_data'],
    <String>['config', 'templates'],
    <String>['conversations'],
    <String>['conversations', 'assistant'],
    <String>['conversations', 'sessions'],
    <String>['executions'],
    <String>['executions', 'task_runs'],
    <String>['projects'],
    <String>['projects', 'code'],
    <String>['projects', 'novel'],
    <String>['projects', 'image'],
    <String>['projects', 'other'],
    <String>['skills'],
    <String>['skills', 'installed'],
    <String>['logs'],
    <String>['logs', 'token'],
    <String>['logs', 'system'],
    <String>['archive'],
    <String>['tmp'],
  ];

  static const Map<String, String> _templateFiles = <String, String>{
    'config/templates/assistant_profile.template.jsonc': '''
{
  // EN: Schema version for profile payload.
  // ZH: assistant profile schema version.
  "schema_version": "1.0.0",
  // EN: Stable assistant identifier.
  // ZH: assistant unique id.
  "assistant_id": "assistant_default",
  // EN: Assistant nickname shown in UI.
  // ZH: assistant display nickname.
  "nickname": "Aide Assistant",
  // EN: Assistant identity setting.
  // ZH: identity setting.
  "identity": "A dedicated AI assistant for planning, execution and delivery",
  // EN: Appearance descriptor used by profile UI.
  // ZH: profile appearance text.
  "appearance": "Short hair, dark hoodie, minimalist desk style",
  // EN: Personality definition.
  // ZH: personality setting.
  "personality": "Calm, practical, detail-oriented and honest about uncertainty",
  // EN: Conversation style.
  // ZH: dialogue style.
  "dialogue_style": "Professional, direct, conclusion first, details next",
  // EN: Speaking style.
  // ZH: speaking style.
  "style": "Professional, direct, conclusion first",
  // EN: Editable base system prompt.
  // ZH: editable base prompt.
  "system_prompt": "Always provide a concrete answer first. Keep assumptions explicit.",
  // EN: Legacy compatibility field.
  // ZH: keep same as system_prompt if needed.
  "base_prompt": "Always provide a concrete answer first. Keep assumptions explicit.",
  // EN: Selected channel id.
  // ZH: selected model channel id.
  "channel_id": "default_channel",
  // EN: Legacy compatibility field.
  // ZH: keep same as channel_id if needed.
  "channelId": "default_channel",
  // EN: Default model name.
  // ZH: default model.
  "model": "gpt-5.2",
  // EN: Base64 avatar payload.
  // ZH: avatar base64.
  "avatar_base64": "",
  // EN: Legacy compatibility field.
  // ZH: keep same as avatar_base64 if needed.
  "avatar": "",
  // EN: Writable workspace path snapshot.
  // ZH: writable folder map snapshot.
  "workspace": {
    "assistant_config": "",
    "assistant_conversation": "",
    "projects_root": ""
  },
  // EN: Creation timestamp (ISO-8601).
  // ZH: created time.
  "created_at": "2026-03-30T00:00:00.000+08:00",
  // EN: Last updated timestamp (ISO-8601).
  // ZH: updated time.
  "updated_at": "2026-03-30T00:00:00.000+08:00",
  // EN: Legacy compatibility field.
  // ZH: keep same as updated_at if needed.
  "updatedAt": "2026-03-30T00:00:00.000+08:00"
}
''',
    'config/templates/session_config.template.jsonc': '''
{
  // EN: Schema version for session config.
  // ZH: session schema version.
  "schema_version": "1.0.0",
  // EN: Session id.
  // ZH: session unique id.
  "id": "session_001",
  // EN: Session title.
  // ZH: session title.
  "title": "Workflow Discussion",
  // EN: Conversation tone/style.
  // ZH: default conversation style.
  "conversationStyle": "Concise and practical",
  // EN: Main orchestrator agent id.
  // ZH: main orchestrator id.
  "orchestratorAgentId": "agent_main",
  // EN: Runtime intent summary.
  // ZH: orchestrator intent.
  "orchestratorIntent": "",
  // EN: Runtime reasoning chain summary.
  // ZH: orchestrator reasoning chain.
  "orchestratorChain": "",
  // EN: Collaboration links (source to target).
  // ZH: source-target flow links.
  "flowLinks": [
    {
      "sourceId": "user",
      "targetId": "agent1"
    },
    {
      "sourceId": "agent1",
      "targetId": "agent2"
    }
  ],
  // EN: Flow node positions on editor canvas.
  // ZH: canvas positions for nodes.
  "flowPositions": {
    "user": {
      "dx": 0,
      "dy": 0
    },
    "agent1": {
      "dx": -180,
      "dy": 120
    },
    "agent2": {
      "dx": 180,
      "dy": 120
    }
  },
  // EN: Runtime sidecar data files.
  // ZH: referenced data files.
  "runtimeRefs": {
    "messagesFile": "messages.json",
    "stepsFile": "steps.json",
    "agentsFile": "agents.json"
  },
  // EN: Last updated timestamp (ISO-8601).
  // ZH: updated time.
  "updatedAt": "2026-03-30T00:00:00.000+08:00"
}
''',
  };

  static Future<Directory> resolveRootDirectory() async {
    final Directory appDir = await getApplicationDocumentsDirectory();
    final Directory root = Directory(
      _join(
        appDir.path,
        <String>[rootFolderName],
      ),
    );
    if (!await root.exists()) {
      await root.create(recursive: true);
    }
    return root;
  }

  static Future<void> ensureStandardLayout() async {
    for (final List<String> segments in _defaultLayout) {
      await ensureDirectory(segments);
    }
    await _ensureTemplateFiles();
  }

  static Future<Directory> ensureDirectory(List<String> segments) async {
    final Directory root = await resolveRootDirectory();
    final Directory dir = Directory(_join(root.path, segments));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  static Future<File> ensureFile({
    required List<String> directorySegments,
    required String fileName,
  }) async {
    final Directory dir = await ensureDirectory(directorySegments);
    return File('${dir.path}${Platform.pathSeparator}$fileName');
  }

  static Future<File> ensureFileByRelativePath(String relativePath) async {
    final List<String> parts = relativePath
        .split(RegExp(r'[\\/]'))
        .map((String item) => item.trim())
        .where((String item) => item.isNotEmpty)
        .toList(growable: false);
    if (parts.isEmpty) {
      throw ArgumentError('relativePath cannot be empty');
    }
    final String fileName = parts.last;
    final List<String> dirs = parts.length == 1
        ? const <String>[]
        : parts.sublist(0, parts.length - 1);
    return ensureFile(directorySegments: dirs, fileName: fileName);
  }

  static Future<void> _ensureTemplateFiles() async {
    for (final MapEntry<String, String> entry in _templateFiles.entries) {
      final File file = await ensureFileByRelativePath(entry.key);
      if (await file.exists()) {
        continue;
      }
      await file.writeAsString(entry.value.trimLeft(), flush: true);
    }
  }

  static String _join(String base, List<String> segments) {
    String value = base;
    for (final String segment in segments) {
      final String trimmed = segment.trim();
      if (trimmed.isEmpty) continue;
      value = '$value${Platform.pathSeparator}$trimmed';
    }
    return value;
  }
}
