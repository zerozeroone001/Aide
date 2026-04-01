part of '../../../home_page.dart';

mixin _HomeSkillsRepositoryController
    on State<HomePage>, _HomeStateStore, _HomeAssistantWorkspaceController {
  static const String _skillMetaFileName = 'skill.meta.json';
  static const int _maxSkillFileScan = 240;

  Future<Directory> _skillsInstalledRootDir() {
    return AppDataHome.ensureDirectory(<String>['skills', 'installed']);
  }

  Future<void> _loadSkillsFromStorage() async {
    final List<_SkillItem> merged = await _readAndMergeSkillItems();
    if (!mounted) {
      _skillItems = merged;
      return;
    }
    setState(() {
      _skillItems = merged;
    });
  }

  Future<void> _installVisualSkillDraft({
    required String name,
    required String description,
    required _SkillSource source,
    required List<_SkillDraftFile> files,
    required bool hasScripts,
    required bool hasReferences,
    required bool hasAssets,
    bool clearExisting = true,
  }) async {
    final String skillName = name.trim();
    final String skillDescription = description.trim();
    if (skillName.isEmpty || skillDescription.isEmpty) {
      throw StateError('Skill name/description is empty.');
    }
    if (files.isEmpty) {
      throw StateError('No draft files to persist.');
    }

    final Directory skillDir = await _prepareSkillInstallDir(
      skillName,
      clearExisting: clearExisting,
    );
    bool hasSkillMarkdown = false;
    for (final _SkillDraftFile file in files) {
      final String normalized = _normalizeSkillRelativePath(file.path);
      if (normalized.isEmpty) continue;
      if (normalized == 'SKILL.md') {
        hasSkillMarkdown = true;
      }
      final File output = File(
        '${skillDir.path}${Platform.pathSeparator}${_platformPath(normalized)}',
      );
      await output.parent.create(recursive: true);
      await output.writeAsString(file.content, flush: true);
    }

    if (!hasSkillMarkdown) {
      final File fallbackSkill = File(
        '${skillDir.path}${Platform.pathSeparator}SKILL.md',
      );
      final String fallbackContent = '''
---
name: $skillName
description: $skillDescription
---
''';
      await fallbackSkill.writeAsString(fallbackContent.trimLeft(),
          flush: true);
    }

    await _writeSkillMetaFile(
      skillDir: skillDir,
      name: skillName,
      description: skillDescription,
      source: source,
      hasScripts: hasScripts,
      hasReferences: hasReferences,
      hasAssets: hasAssets,
    );
  }

  Future<void> _installImportedSkillZipBytes({
    required _SkillImportPreview preview,
    required List<int> zipBytes,
  }) async {
    final Archive archive = ZipDecoder().decodeBytes(zipBytes);
    final String stripRoot = _sharedArchiveTopLevel(archive);
    final Directory skillDir = await _prepareSkillInstallDir(preview.name);

    bool hasSkillMarkdown = false;
    for (final ArchiveFile file in archive) {
      if (!file.isFile) continue;
      final String normalized = _normalizeArchiveEntryPath(
        file.name,
        stripRoot: stripRoot,
      );
      if (normalized.isEmpty) {
        continue;
      }
      if (normalized == 'SKILL.md') {
        hasSkillMarkdown = true;
      }
      final List<int> bytes = _archiveFileBytes(file);
      final File output = File(
        '${skillDir.path}${Platform.pathSeparator}${_platformPath(normalized)}',
      );
      await output.parent.create(recursive: true);
      await output.writeAsBytes(bytes, flush: true);
    }

    if (!hasSkillMarkdown) {
      throw StateError('SKILL.md missing in imported archive.');
    }

    await _writeSkillMetaFile(
      skillDir: skillDir,
      name: preview.name,
      description: preview.description,
      source: _SkillSource.imported,
      hasScripts: preview.hasScripts,
      hasReferences: preview.hasReferences,
      hasAssets: preview.hasAssets,
    );
  }

  Future<List<_SkillItem>> _readAndMergeSkillItems() async {
    final List<_SkillItem> installed = await _readInstalledSkillItems();
    if (installed.isEmpty) {
      return List<_SkillItem>.from(_mockSkills);
    }

    final Map<String, _SkillItem> merged = <String, _SkillItem>{
      for (final _SkillItem builtIn in _mockSkills) builtIn.name: builtIn,
    };
    for (final _SkillItem skill in installed) {
      merged[skill.name] = skill;
    }

    final List<_SkillItem> result = merged.values.toList(growable: false);
    result.sort(
        (_SkillItem a, _SkillItem b) => b.updatedAt.compareTo(a.updatedAt));
    return result;
  }

  Future<List<_SkillItem>> _readInstalledSkillItems() async {
    final Directory root = await _skillsInstalledRootDir();
    final List<_SkillItem> result = <_SkillItem>[];
    final List<FileSystemEntity> entities = await root.list().toList();

    for (final FileSystemEntity entity in entities) {
      if (entity is! Directory) {
        continue;
      }
      final _SkillItem? item = await _readSingleInstalledSkill(entity);
      if (item != null) {
        result.add(item);
      }
    }

    result.sort(
        (_SkillItem a, _SkillItem b) => b.updatedAt.compareTo(a.updatedAt));
    return result;
  }

  Future<_SkillItem?> _readSingleInstalledSkill(Directory directory) async {
    final File metaFile =
        File('${directory.path}${Platform.pathSeparator}$_skillMetaFileName');
    final File skillFile =
        File('${directory.path}${Platform.pathSeparator}SKILL.md');

    Map<String, dynamic> meta = <String, dynamic>{};
    if (await metaFile.exists()) {
      try {
        final dynamic decoded = jsonDecode(await metaFile.readAsString());
        if (decoded is Map<dynamic, dynamic>) {
          meta = decoded.map(
            (dynamic key, dynamic value) =>
                MapEntry<String, dynamic>(key.toString(), value),
          );
        }
      } catch (_) {
        meta = <String, dynamic>{};
      }
    }

    String name = meta['name']?.toString().trim() ?? '';
    String description = meta['description']?.toString().trim() ?? '';
    if (await skillFile.exists()) {
      try {
        final String raw = await skillFile.readAsString();
        final Map<String, String> frontmatter = _parseSkillFrontmatter(raw);
        if (name.isEmpty) {
          name = frontmatter['name']?.trim() ?? '';
        }
        if (description.isEmpty) {
          description = frontmatter['description']?.trim() ?? '';
        }
      } catch (_) {
        // Ignore invalid markdown file and rely on meta/defaults.
      }
    }

    if (name.isEmpty) {
      name = _lastPathSegment(directory.path);
    }
    if (name.isEmpty) {
      return null;
    }
    if (description.isEmpty) {
      description = 'Installed skill: $name';
    }

    final DateTime updatedAt =
        _tryParseDateTime(meta['updatedAt']?.toString()) ??
            _tryParseDateTime(meta['updated_at']?.toString()) ??
            await _safeDirectoryModifiedTime(directory) ??
            DateTime.now();

    final bool hasScripts = await Directory(
      '${directory.path}${Platform.pathSeparator}scripts',
    ).exists();
    final bool hasReferences = await Directory(
      '${directory.path}${Platform.pathSeparator}references',
    ).exists();
    final bool hasAssets = await Directory(
      '${directory.path}${Platform.pathSeparator}assets',
    ).exists();

    return _SkillItem(
      name: name,
      description: description,
      source: _skillSourceFromRaw(meta['source']?.toString()),
      updatedAt: updatedAt,
      hasScripts: meta.containsKey('hasScripts')
          ? meta['hasScripts'] == true
          : hasScripts,
      hasReferences: meta.containsKey('hasReferences')
          ? meta['hasReferences'] == true
          : hasReferences,
      hasAssets:
          meta.containsKey('hasAssets') ? meta['hasAssets'] == true : hasAssets,
      installedPath: directory.path,
    );
  }

  Future<void> _writeSkillMetaFile({
    required Directory skillDir,
    required String name,
    required String description,
    required _SkillSource source,
    required bool hasScripts,
    required bool hasReferences,
    required bool hasAssets,
  }) async {
    final File metaFile =
        File('${skillDir.path}${Platform.pathSeparator}$_skillMetaFileName');
    final Map<String, dynamic> payload = <String, dynamic>{
      'schema_version': '1.0.0',
      'name': name,
      'description': description,
      'source': source.name,
      'hasScripts': hasScripts,
      'hasReferences': hasReferences,
      'hasAssets': hasAssets,
      'updatedAt': DateTime.now().toIso8601String(),
      'installedPath': skillDir.path,
    };
    await metaFile.writeAsString(
      const JsonEncoder.withIndent('  ').convert(payload),
      flush: true,
    );
  }

  Future<Directory> _prepareSkillInstallDir(
    String skillName, {
    bool clearExisting = true,
  }) async {
    final Directory root = await _skillsInstalledRootDir();
    final String safeFolderName = _safeSkillFolderName(skillName);
    final Directory dir =
        Directory('${root.path}${Platform.pathSeparator}$safeFolderName');

    if (await dir.exists() && clearExisting) {
      await _deleteDirectorySafely(dir, root);
    }
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<void> _uninstallSkill(_SkillItem item) async {
    final String installedPath = item.installedPath.trim();
    if (installedPath.isEmpty) {
      throw StateError('Skill is not installed on local storage.');
    }
    final Directory root = await _skillsInstalledRootDir();
    final Directory target = Directory(installedPath);
    if (!await target.exists()) {
      return;
    }
    await _deleteDirectorySafely(target, root);
  }

  Future<_SkillEditorSeed?> _readSkillEditorSeed(_SkillItem item) async {
    final String installedPath = item.installedPath.trim();
    if (installedPath.isEmpty) {
      return null;
    }
    final Directory dir = Directory(installedPath);
    if (!await dir.exists()) {
      return null;
    }

    final List<_SkillDraftFile> files =
        await _readSkillDraftFilesFromDirectory(dir);
    final _SkillDraftFile? skillMarkdown =
        files.cast<_SkillDraftFile?>().firstWhere(
              (_SkillDraftFile? file) => file?.path == 'SKILL.md',
              orElse: () => null,
            );

    final String skillMd = skillMarkdown?.content ?? '';
    final Map<String, String> frontmatter = _parseSkillFrontmatter(skillMd);
    final String name = (frontmatter['name'] ?? item.name).trim();
    final String description =
        (frontmatter['description'] ?? item.description).trim();
    final String workflow = _extractSkillWorkflow(skillMd);

    return _SkillEditorSeed(
      originalName: item.name,
      name: name.isEmpty ? item.name : name,
      description: description.isEmpty ? item.description : description,
      workflow: workflow,
      source: item.source,
      hasScripts: item.hasScripts,
      hasReferences: item.hasReferences,
      hasAssets: item.hasAssets,
      files: files,
    );
  }

  Future<List<_SkillDraftFile>> _readSkillDraftFilesFromDirectory(
    Directory dir,
  ) async {
    final List<_SkillDraftFile> files = <_SkillDraftFile>[];
    await for (final FileSystemEntity entity
        in dir.list(recursive: true, followLinks: false)) {
      if (entity is! File) continue;
      final String relative = _relativePath(dir.path, entity.path);
      if (relative.isEmpty || relative == _skillMetaFileName) continue;
      if (!_isLikelyTextFile(relative)) continue;

      try {
        final List<int> bytes = await entity.readAsBytes();
        if (_containsNullByte(bytes)) continue;
        final String content = utf8.decode(bytes, allowMalformed: true);
        files.add(_SkillDraftFile(path: relative, content: content));
      } catch (_) {
        continue;
      }
    }

    files.sort((_SkillDraftFile a, _SkillDraftFile b) {
      if (a.path == 'SKILL.md') return -1;
      if (b.path == 'SKILL.md') return 1;
      return a.path.compareTo(b.path);
    });
    return files;
  }

  String _relativePath(String root, String fullPath) {
    final String rootNorm = _normalizePath(root);
    final String fullNorm = _normalizePath(fullPath);
    final String prefix = '$rootNorm${Platform.pathSeparator}';
    if (!fullNorm.startsWith(prefix)) {
      return '';
    }
    final String relative = fullNorm.substring(prefix.length);
    return relative.replaceAll(Platform.pathSeparator, '/');
  }

  bool _isLikelyTextFile(String relativePath) {
    final String lower = relativePath.toLowerCase();
    if (lower.endsWith('skill.md')) return true;
    const List<String> extensions = <String>[
      '.md',
      '.txt',
      '.json',
      '.jsonc',
      '.yaml',
      '.yml',
      '.toml',
      '.ini',
      '.cfg',
      '.conf',
      '.py',
      '.js',
      '.ts',
      '.dart',
      '.sh',
      '.ps1',
      '.bat',
      '.csv',
      '.xml',
      '.html',
      '.css',
    ];
    return extensions.any((String ext) => lower.endsWith(ext));
  }

  bool _containsNullByte(List<int> bytes) {
    for (final int b in bytes) {
      if (b == 0) return true;
    }
    return false;
  }

  String _extractSkillWorkflow(String markdown) {
    final String text = markdown.replaceAll('\r\n', '\n');
    if (text.trim().isEmpty) {
      return '';
    }
    final List<String> lines = text.split('\n');
    int start = -1;
    for (int i = 0; i < lines.length; i += 1) {
      final String line = lines[i].trim().toLowerCase();
      if (line == '# workflow' || line == '## workflow') {
        start = i + 1;
        break;
      }
    }
    if (start < 0 || start >= lines.length) {
      return '';
    }

    final List<String> steps = <String>[];
    for (int i = start; i < lines.length; i += 1) {
      final String raw = lines[i];
      final String trimmed = raw.trim();
      if (trimmed.isEmpty) continue;
      if (trimmed.startsWith('#')) break;
      final String normalized = trimmed
          .replaceFirst(RegExp(r'^\d+\.\s*'), '')
          .replaceFirst(RegExp(r'^[-*]\s*'), '')
          .trim();
      if (normalized.isEmpty) continue;
      steps.add(normalized);
    }
    return steps.join('\n');
  }

  Future<void> _deleteDirectorySafely(
    Directory directory,
    Directory root,
  ) async {
    final String rootPath = _normalizePath(root.path);
    final String targetPath = _normalizePath(directory.path);
    final String prefix = '$rootPath${Platform.pathSeparator}';
    if (!targetPath.startsWith(prefix)) {
      throw StateError('Unsafe directory delete blocked: $targetPath');
    }
    await directory.delete(recursive: true);
  }

  Future<DateTime?> _safeDirectoryModifiedTime(Directory dir) async {
    try {
      return (await dir.stat()).modified;
    } catch (_) {
      return null;
    }
  }

  _SkillSource _skillSourceFromRaw(String? raw) {
    switch ((raw ?? '').trim()) {
      case 'builtIn':
        return _SkillSource.builtIn;
      case 'visual':
        return _SkillSource.visual;
      case 'imported':
      default:
        return _SkillSource.imported;
    }
  }

  String _safeSkillFolderName(String name) {
    final String trimmed = name.trim().toLowerCase();
    final String value = trimmed
        .replaceAll(RegExp(r'[^a-z0-9-]'), '-')
        .replaceAll(RegExp(r'-+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    if (value.isEmpty) {
      return 'skill-${DateTime.now().millisecondsSinceEpoch}';
    }
    return value.length <= 64 ? value : value.substring(0, 64);
  }

  String _normalizeArchiveEntryPath(
    String raw, {
    required String stripRoot,
  }) {
    final List<String> segments = raw
        .replaceAll('\\', '/')
        .split('/')
        .map((String item) => item.trim())
        .where((String item) => item.isNotEmpty && item != '.')
        .toList(growable: false);
    if (segments.isEmpty) return '';

    List<String> normalized = segments;
    if (stripRoot.isNotEmpty && segments.first == stripRoot) {
      if (segments.length == 1) return '';
      normalized = segments.sublist(1);
    }
    if (normalized.isEmpty) return '';
    if (normalized.any((String item) => item == '..')) return '';
    if (normalized.first == '__MACOSX') return '';

    return _normalizeSkillRelativePath(normalized.join('/'));
  }

  String _normalizeSkillRelativePath(String path) {
    final List<String> segments = path
        .replaceAll('\\', '/')
        .split('/')
        .map((String item) => item.trim())
        .where((String item) => item.isNotEmpty && item != '.')
        .toList(growable: false);
    if (segments.isEmpty) return '';
    if (segments.any((String item) => item == '..')) return '';
    return segments.join('/');
  }

  String _platformPath(String normalizedPath) {
    return normalizedPath.split('/').join(Platform.pathSeparator);
  }

  String _sharedArchiveTopLevel(Archive archive) {
    String first = '';
    bool hasAllSame = true;

    for (final ArchiveFile file in archive) {
      if (!file.isFile) continue;
      final List<String> segments = file.name
          .replaceAll('\\', '/')
          .split('/')
          .map((String item) => item.trim())
          .where((String item) => item.isNotEmpty)
          .toList(growable: false);
      if (segments.isEmpty) continue;
      final String head = segments.first;
      if (first.isEmpty) {
        first = head;
        continue;
      }
      if (head != first) {
        hasAllSame = false;
        break;
      }
    }

    if (!hasAllSame || first.isEmpty) return '';
    if (first == 'scripts' ||
        first == 'references' ||
        first == 'assets' ||
        first == 'SKILL.md') {
      return '';
    }
    return first;
  }

  List<int> _archiveFileBytes(ArchiveFile file) {
    final dynamic content = file.content;
    if (content is List<int>) {
      return content;
    }
    if (content is Uint8List) {
      return content;
    }
    if (content is String) {
      return utf8.encode(content);
    }
    throw StateError('Unsupported archive content for ${file.name}');
  }

  DateTime? _tryParseDateTime(String? raw) {
    final String value = (raw ?? '').trim();
    if (value.isEmpty) return null;
    final DateTime? parsed = DateTime.tryParse(value);
    if (parsed == null) return null;
    return parsed.isUtc ? parsed.toLocal() : parsed;
  }

  String _normalizePath(String value) {
    return value.replaceAll('/', Platform.pathSeparator).replaceAll(
          '\\',
          Platform.pathSeparator,
        );
  }

  String _lastPathSegment(String path) {
    final List<String> parts = path
        .split(RegExp(r'[\\/]'))
        .map((String item) => item.trim())
        .where((String item) => item.isNotEmpty)
        .toList(growable: false);
    if (parts.isEmpty) return '';
    return parts.last;
  }

  Map<String, String> _parseSkillFrontmatter(String markdown) {
    final String input = markdown.replaceAll('\r\n', '\n');
    if (!input.startsWith('---\n')) {
      return <String, String>{};
    }
    final int end = input.indexOf('\n---', 4);
    if (end < 0) {
      return <String, String>{};
    }

    final String yaml = input.substring(4, end).trim();
    if (yaml.isEmpty) {
      return <String, String>{};
    }

    final Map<String, String> result = <String, String>{};
    for (final String line in yaml.split('\n')) {
      final int idx = line.indexOf(':');
      if (idx <= 0) continue;
      final String key = line.substring(0, idx).trim();
      final String value = line.substring(idx + 1).trim();
      if (key.isEmpty || value.isEmpty) continue;
      result[key] = value;
    }
    return result;
  }

  String _assistantSkillCatalogPrompt() {
    if (_skillItems.isEmpty) {
      return '- no installed skill';
    }
    final List<_SkillItem> ordered = List<_SkillItem>.from(_skillItems)
      ..sort(
          (_SkillItem a, _SkillItem b) => b.updatedAt.compareTo(a.updatedAt));
    final Iterable<_SkillItem> top = ordered.take(_maxSkillFileScan);
    return top.map((_SkillItem skill) {
      final String time = skill.updatedAt.toIso8601String();
      final String path =
          skill.installedPath.trim().isEmpty ? '-' : skill.installedPath;
      return '- ${skill.name} | ${skill.source.name} | $time | path=$path | ${skill.description}';
    }).join('\n');
  }
}
