part of '../../home_page.dart';

mixin _HomeController
    on
        State<HomePage>,
        _HomeStateStore,
        _HomeAiProviderController,
        _HomeAssistantWorkspaceController,
        _HomeSkillsRepositoryController,
        _HomeAssistantController {
  static const String _modelChannelStorageKey = 'ai.model.channels';
  static const String _conversationStorageKey = 'chat.sessions.local';

  Future<void> _load() async {
    await _ensureUnifiedDataHomeLayout();
    logInfo('Unified data home ready at $_assistantWorkspaceRootPath',
        scope: 'storage');
    unawaited(_loadServiceStatus());

    await Future.wait(<Future<void>>[
      _loadAiProviderSettings(),
      _loadModelChannels(),
      _loadConversationSessions(),
      _loadSkillsFromStorage(),
    ]);
    await _loadAssistantData();
    unawaited(_loadDashboardStats());
    unawaited(_refreshSystemMonitorSnapshot());
    _startSystemMonitorTicker();
    unawaited(_syncAllAssistantWorkspaceSnapshots());
  }

  Future<void> _loadServiceStatus() async {
    try {
      final Map<String, dynamic> data = await ApiClient().health();
      if (!mounted) return;
      setState(() {
        status = data['status']?.toString() ?? 'service: unknown';
      });
    } catch (_) {
      logWarn('Service health check failed.', scope: 'service');
      if (!mounted) return;
      setState(() {
        status = 'service unavailable';
      });
    }
  }

  Future<void> _loadDashboardStats() async {
    if (mounted) {
      setState(() {
        _loadingDashboardStats = true;
        _dashboardStatsError = '';
      });
    }

    final List<_DashboardTokenLogEntry> localEntries =
        await _readDashboardTokenLogs(maxDays: 16, maxEntries: 60000);
    final _DashboardStatsSnapshot? localSnapshot =
        _buildDashboardStatsFromTokenLogs(localEntries);
    if (mounted) {
      setState(() {
        _dashboardTokenLogs
          ..clear()
          ..addAll(localEntries);
        if (_dashboardStats == null && localSnapshot != null) {
          _dashboardStats = localSnapshot;
          _dashboardUpdatedAt = localSnapshot.updatedAt;
        }
      });
    } else {
      _dashboardTokenLogs
        ..clear()
        ..addAll(localEntries);
      if (_dashboardStats == null && localSnapshot != null) {
        _dashboardStats = localSnapshot;
        _dashboardUpdatedAt = localSnapshot.updatedAt;
      }
    }

    try {
      final Map<String, dynamic> data = await ApiClient().homeDashboardStats();
      final _DashboardStatsSnapshot snapshot =
          _DashboardStatsSnapshot.fromJson(data);
      if (!mounted) return;
      setState(() {
        _dashboardStats = snapshot;
        _dashboardUpdatedAt = snapshot.updatedAt;
        _dashboardStatsError = '';
      });
    } catch (error) {
      logWarn('Remote dashboard stats load failed: $error', scope: 'dashboard');
      if (!mounted) return;
      setState(() {
        _dashboardTokenLogs
          ..clear()
          ..addAll(localEntries);
        if (localSnapshot != null) {
          _dashboardStats = localSnapshot;
          _dashboardUpdatedAt = localSnapshot.updatedAt;
          _dashboardStatsError = '';
        } else {
          _dashboardStatsError =
              '\u4eea\u8868\u76d8\u7edf\u8ba1\u52a0\u8f7d\u5931\u8d25';
        }
      });
    } finally {
      if (!mounted) return;
      setState(() {
        _loadingDashboardStats = false;
      });
    }
  }

  void _startSystemMonitorTicker() {
    _systemMonitorTimer?.cancel();
    _systemMonitorTimer = Timer.periodic(
      const Duration(seconds: 20),
      (_) {
        if (!mounted) return;
        if (_selectedMenu != 0) return;
        unawaited(_refreshSystemMonitorSnapshot(silent: true));
      },
    );
  }

  Future<void> _refreshSystemMonitorSnapshot({bool silent = false}) async {
    if (_loadingSystemMonitor) return;
    if (mounted) {
      setState(() {
        if (!silent) {
          _loadingSystemMonitor = true;
        }
        if (!silent) {
          _systemMonitorError = '';
        }
      });
    } else {
      if (!silent) {
        _loadingSystemMonitor = true;
        _systemMonitorError = '';
      }
    }

    try {
      final _SystemMonitorSnapshot next = await _collectSystemMonitorSnapshot();
      if (!mounted) return;
      setState(() {
        _systemMonitor = next;
      });
    } catch (error) {
      logWarn('System monitor refresh failed: $error', scope: 'monitor');
      if (!mounted) return;
      setState(() {
        _systemMonitorError = '系统监控刷新失败: $error';
      });
    } finally {
      if (mounted) {
        setState(() {
          _loadingSystemMonitor = false;
        });
      } else {
        _loadingSystemMonitor = false;
      }
    }
  }

  Future<_SystemMonitorSnapshot> _collectSystemMonitorSnapshot() async {
    final DateTime now = DateTime.now();
    final Directory root = await AppDataHome.resolveRootDirectory();
    final _DataHomeAggregate aggregate =
        await _collectDataHomeAggregate(root, maxEntries: 3000);

    final String dateText = _monitorDateText(now);
    final String tokenLogPath = '${root.path}${Platform.pathSeparator}logs'
        '${Platform.pathSeparator}token${Platform.pathSeparator}$dateText.ndjson';
    final String systemLogPath = '${root.path}${Platform.pathSeparator}logs'
        '${Platform.pathSeparator}system${Platform.pathSeparator}$dateText.log';

    final int tokenLines = await _countFileLines(File(tokenLogPath));
    final int systemLines = await _countFileLines(File(systemLogPath));
    final int chatMessages = _sessionItems.fold<int>(
      0,
      (int sum, _MockSession session) => sum + session.messages.length,
    );

    return _SystemMonitorSnapshot(
      collectedAt: now,
      platformLabel: Platform.operatingSystem,
      cpuCores: Platform.numberOfProcessors,
      processMemoryMb: (ProcessInfo.currentRss / (1024 * 1024)).round(),
      dataHomePath: root.path,
      dataHomeFileCount: aggregate.fileCount,
      dataHomeDirectoryCount: aggregate.directoryCount,
      dataHomeTotalBytes: aggregate.totalBytes,
      tokenLogLinesToday: tokenLines,
      systemLogLinesToday: systemLines,
      sessionCount: _sessionItems.length,
      chatMessageCount: chatMessages,
      assistantMessageCount: _assistantMessages.length,
      activeStreamCount:
          _chatStreamingMessageIds.length + (_sendingAssistantMessage ? 1 : 0),
      uptimeSeconds: now.difference(_appStartedAt).inSeconds,
      serviceStatus: status,
    );
  }

  Future<_DataHomeAggregate> _collectDataHomeAggregate(
    Directory root, {
    required int maxEntries,
  }) async {
    int fileCount = 0;
    int directoryCount = 0;
    int totalBytes = 0;
    int seen = 0;

    await for (final FileSystemEntity entity
        in root.list(recursive: true, followLinks: false)) {
      if (seen >= maxEntries) break;
      seen++;
      if (entity is File) {
        fileCount++;
        try {
          final int size = await entity.length();
          totalBytes += size;
        } catch (_) {
          // Ignore unreadable file.
        }
        continue;
      }
      if (entity is Directory) {
        directoryCount++;
      }
    }

    return _DataHomeAggregate(
      fileCount: fileCount,
      directoryCount: directoryCount,
      totalBytes: totalBytes,
    );
  }

  Future<int> _countFileLines(File file) async {
    if (!await file.exists()) {
      return 0;
    }
    int count = 0;
    await for (final String _ in file
        .openRead()
        .transform(utf8.decoder)
        .transform(const LineSplitter())) {
      count++;
      if (count >= 200000) {
        break;
      }
    }
    return count;
  }

  String _monitorDateText(DateTime value) {
    final String year = value.year.toString().padLeft(4, '0');
    final String month = value.month.toString().padLeft(2, '0');
    final String day = value.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  Future<List<_DashboardTokenLogEntry>> _readDashboardTokenLogs({
    required int maxDays,
    required int maxEntries,
  }) async {
    try {
      final Directory root = await AppDataHome.resolveRootDirectory();
      final Directory tokenDir = Directory(
        '${root.path}${Platform.pathSeparator}logs'
        '${Platform.pathSeparator}token',
      );
      if (!await tokenDir.exists()) {
        return const <_DashboardTokenLogEntry>[];
      }

      List<File> files = (await tokenDir
              .list(followLinks: false)
              .where((FileSystemEntity entity) => entity is File)
              .cast<File>()
              .toList())
          .where((File file) => file.path.toLowerCase().endsWith('.ndjson'))
          .toList(growable: false);

      files.sort((File a, File b) => a.path.compareTo(b.path));
      if (files.length > maxDays) {
        files = files.sublist(files.length - maxDays);
      }

      final List<_DashboardTokenLogEntry> entries = <_DashboardTokenLogEntry>[];
      for (final File file in files) {
        await for (final String line in file
            .openRead()
            .transform(utf8.decoder)
            .transform(const LineSplitter())) {
          if (entries.length >= maxEntries) {
            break;
          }
          final _DashboardTokenLogEntry? entry =
              _parseDashboardTokenLogLine(line);
          if (entry != null) {
            entries.add(entry);
          }
        }
      }

      entries.sort((_DashboardTokenLogEntry a, _DashboardTokenLogEntry b) =>
          a.timestamp.compareTo(b.timestamp));
      return entries;
    } catch (error) {
      logWarn('Read dashboard token logs failed: $error', scope: 'dashboard');
      return const <_DashboardTokenLogEntry>[];
    }
  }

  _DashboardTokenLogEntry? _parseDashboardTokenLogLine(String line) {
    final String text = line.trim();
    if (text.isEmpty) return null;
    try {
      final dynamic decoded = jsonDecode(text);
      if (decoded is! Map<dynamic, dynamic>) return null;
      final Map<String, dynamic> payload = Map<String, dynamic>.from(decoded);

      final DateTime? ts = DateTime.tryParse(payload['ts']?.toString() ?? '');
      if (ts == null) return null;

      final int inputRaw = _parseDashboardInt(payload['input_tokens']) ??
          _parseDashboardInt(payload['input_chars']) ??
          _parseDashboardInt(payload['input']) ??
          0;
      final int outputRaw = _parseDashboardInt(payload['output_tokens']) ??
          _parseDashboardInt(payload['output_chars']) ??
          _parseDashboardInt(payload['output']) ??
          0;
      final int inputTokens = math.max(0, inputRaw);
      final int outputTokens = math.max(0, outputRaw);
      final int totalTokens = math.max(
        0,
        _parseDashboardInt(payload['token_total']) ??
            (inputTokens + outputTokens),
      );

      final String provider = payload['provider']?.toString().trim() ?? '';
      final String model = payload['model']?.toString().trim() ?? '';
      final bool success = payload['success'] == true ||
          payload['success']?.toString().toLowerCase() == 'true';

      return _DashboardTokenLogEntry(
        timestamp: ts.isUtc ? ts.toLocal() : ts,
        provider: provider,
        model: model,
        inputTokens: inputTokens,
        outputTokens: outputTokens,
        totalTokens: totalTokens,
        success: success,
      );
    } catch (_) {
      return null;
    }
  }

  int? _parseDashboardInt(dynamic value) {
    if (value is int) return value;
    if (value is double) return value.round();
    return int.tryParse(value?.toString() ?? '');
  }

  _DashboardStatsSnapshot? _buildDashboardStatsFromTokenLogs(
    List<_DashboardTokenLogEntry> entries,
  ) {
    if (entries.isEmpty) return null;

    final DateTime now = DateTime.now();
    final DateTime currentStart = now.subtract(const Duration(hours: 24));
    final DateTime previousStart = now.subtract(const Duration(hours: 48));

    final List<_DashboardTokenLogEntry> current = entries
        .where((_DashboardTokenLogEntry entry) =>
            !entry.timestamp.isBefore(currentStart) &&
            !entry.timestamp.isAfter(now))
        .toList(growable: false);
    if (current.isEmpty) return null;

    final List<_DashboardTokenLogEntry> previous = entries
        .where((_DashboardTokenLogEntry entry) =>
            !entry.timestamp.isBefore(previousStart) &&
            entry.timestamp.isBefore(currentStart))
        .toList(growable: false);

    final int totalRequests = current.length;
    final int successRequests =
        current.where((_DashboardTokenLogEntry item) => item.success).length;
    final int failedRequests = totalRequests - successRequests;
    final int inputTokens = current.fold<int>(
      0,
      (int sum, _DashboardTokenLogEntry item) => sum + item.inputTokens,
    );
    final int outputTokens = current.fold<int>(
      0,
      (int sum, _DashboardTokenLogEntry item) => sum + item.outputTokens,
    );
    final int totalTokens = current.fold<int>(
      0,
      (int sum, _DashboardTokenLogEntry item) => sum + item.totalTokens,
    );
    final int previousRequests = previous.length;
    final int previousTokens = previous.fold<int>(
      0,
      (int sum, _DashboardTokenLogEntry item) => sum + item.totalTokens,
    );

    final DateTime updatedAt = current
        .map((_DashboardTokenLogEntry item) => item.timestamp)
        .reduce((DateTime a, DateTime b) => a.isAfter(b) ? a : b);

    return _DashboardStatsSnapshot(
      updatedAt: updatedAt,
      totalTokens: totalTokens,
      inputTokens: inputTokens,
      outputTokens: outputTokens,
      totalRequests: totalRequests,
      successRequests: successRequests,
      failedRequests: failedRequests,
      avgRpm: totalRequests / 1440,
      avgTpm: totalTokens / 1440,
      successRate:
          totalRequests == 0 ? 0 : (successRequests / totalRequests) * 100,
      requestChangePct24h:
          _computeDashboardChangePct(totalRequests, previousRequests),
      tokenChangePct24h:
          _computeDashboardChangePct(totalTokens, previousTokens),
    );
  }

  double _computeDashboardChangePct(int current, int previous) {
    if (previous <= 0) {
      return current <= 0 ? 0 : 100;
    }
    return ((current - previous) / previous) * 100;
  }

  Future<Directory> _conversationRootDir() {
    return AppDataHome.ensureDirectory(<String>['conversations', 'sessions']);
  }

  Future<Directory> _legacyConversationRootDir() async {
    final Directory root = await AppDataHome.resolveRootDirectory();
    return Directory('${root.path}${Platform.pathSeparator}sessions');
  }

  Future<Directory> _sessionDir(String sessionId) async {
    final Directory root = await _conversationRootDir();
    final String safeId = sessionId.replaceAll(RegExp(r'[^A-Za-z0-9_\-]'), '_');
    final Directory dir =
        Directory('${root.path}${Platform.pathSeparator}$safeId');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<void> _loadConversationSessions() async {
    List<_MockSession> sessions = await _readSessionsFromFolders();

    if (sessions.isEmpty) {
      sessions = await _readSessionsFromLegacyFolders();
      if (sessions.isNotEmpty) {
        _sessionItems
          ..clear()
          ..addAll(sessions);
        await _persistConversationSessions();
      }
    }

    if (sessions.isEmpty) {
      sessions = await _readSessionsFromLegacyStorage();
      if (sessions.isNotEmpty) {
        _sessionItems
          ..clear()
          ..addAll(sessions);
        await _persistConversationSessions();
      }
    }

    if (sessions.isEmpty) {
      sessions = List<_MockSession>.from(_mockChatData.sessions);
    }

    if (!mounted) return;
    setState(() {
      _sessionItems
        ..clear()
        ..addAll(sessions);
      if (_selectedConversation >= _sessionItems.length) {
        _selectedConversation =
            _sessionItems.isEmpty ? 0 : _sessionItems.length - 1;
      }
    });
  }

  Future<List<_MockSession>> _readSessionsFromFolders() async {
    try {
      final Directory root = await _conversationRootDir();
      return _readSessionsFromRoot(root);
    } catch (_) {
      return <_MockSession>[];
    }
  }

  Future<List<_MockSession>> _readSessionsFromLegacyFolders() async {
    try {
      final Directory root = await _legacyConversationRootDir();
      if (!await root.exists()) {
        return <_MockSession>[];
      }
      return _readSessionsFromRoot(root);
    } catch (_) {
      return <_MockSession>[];
    }
  }

  Future<List<_MockSession>> _readSessionsFromRoot(Directory root) async {
    final List<FileSystemEntity> entities = await root.list().toList();
    final List<_MockSession> sessions = <_MockSession>[];

    for (final FileSystemEntity entity in entities) {
      if (entity is! Directory) continue;
      final File sessionFile =
          File('${entity.path}${Platform.pathSeparator}session.json');
      final File agentsFile =
          File('${entity.path}${Platform.pathSeparator}agents.json');
      final File messagesFile =
          File('${entity.path}${Platform.pathSeparator}messages.json');
      final File stepsFile =
          File('${entity.path}${Platform.pathSeparator}steps.json');
      if (!await sessionFile.exists() || !await agentsFile.exists()) {
        continue;
      }

      final String sessionRaw = await sessionFile.readAsString();
      final String agentsRaw = await agentsFile.readAsString();
      final dynamic sessionDecoded = jsonDecode(sessionRaw);
      final dynamic agentsDecoded = jsonDecode(agentsRaw);
      if (sessionDecoded is! Map || agentsDecoded is! List) {
        continue;
      }

      final Map<String, dynamic> sessionMap =
          Map<String, dynamic>.from(sessionDecoded as Map<dynamic, dynamic>);
      final List<_SessionAgent> agents = agentsDecoded
          .whereType<Map<dynamic, dynamic>>()
          .map(
            (Map<dynamic, dynamic> entry) => _SessionAgent.fromJson(
              entry.map(
                (dynamic key, dynamic value) =>
                    MapEntry<String, dynamic>(key.toString(), value),
              ),
            ),
          )
          .where((_SessionAgent item) => item.id.trim().isNotEmpty)
          .toList(growable: false);

      dynamic messagesPayload;
      if (await messagesFile.exists()) {
        try {
          messagesPayload = jsonDecode(await messagesFile.readAsString());
        } catch (_) {
          messagesPayload = null;
        }
      }

      dynamic stepsPayload;
      if (await stepsFile.exists()) {
        try {
          stepsPayload = jsonDecode(await stepsFile.readAsString());
        } catch (_) {
          stepsPayload = null;
        }
      }

      final List<dynamic> messageList = messagesPayload is List<dynamic>
          ? messagesPayload
          : (sessionMap['messages'] as List<dynamic>? ?? <dynamic>[]);
      List<dynamic> stepList = <dynamic>[];
      String orchestratorIntent =
          sessionMap['orchestratorIntent']?.toString() ?? '';
      String orchestratorChain =
          sessionMap['orchestratorChain']?.toString() ?? '';
      if (stepsPayload is Map<dynamic, dynamic>) {
        final Map<String, dynamic> stepsMap = Map<String, dynamic>.from(
          stepsPayload,
        );
        stepList = (stepsMap['thoughtSteps'] as List<dynamic>? ?? <dynamic>[]);
        orchestratorIntent =
            stepsMap['orchestratorIntent']?.toString() ?? orchestratorIntent;
        orchestratorChain =
            stepsMap['orchestratorChain']?.toString() ?? orchestratorChain;
      } else if (stepsPayload is List<dynamic>) {
        stepList = stepsPayload;
      } else {
        stepList =
            (sessionMap['thoughtSteps'] as List<dynamic>? ?? <dynamic>[]);
      }

      final _MockSession restored = _MockSession.fromJson(
        <String, dynamic>{
          ...sessionMap,
          'orchestratorIntent': orchestratorIntent,
          'orchestratorChain': orchestratorChain,
          'agents': agents
              .map((_SessionAgent item) => item.toJson())
              .toList(growable: false),
          'messages': messageList,
          'thoughtSteps': stepList,
        },
      );

      if (restored.id.trim().isNotEmpty) {
        sessions.add(restored);
      }
    }

    return sessions;
  }

  Future<List<_MockSession>> _readSessionsFromLegacyStorage() async {
    final String? raw =
        await _secureStorageService.read(_conversationStorageKey);
    if (raw == null || raw.trim().isEmpty) {
      return <_MockSession>[];
    }

    try {
      final dynamic decoded = jsonDecode(raw);
      if (decoded is! List<dynamic>) return <_MockSession>[];
      return decoded
          .whereType<Map<dynamic, dynamic>>()
          .map(
            (Map<dynamic, dynamic> entry) => _MockSession.fromJson(
              entry.map(
                (dynamic key, dynamic value) =>
                    MapEntry<String, dynamic>(key.toString(), value),
              ),
            ),
          )
          .where((_MockSession item) => item.id.trim().isNotEmpty)
          .toList(growable: false);
    } catch (_) {
      return <_MockSession>[];
    }
  }

  Future<void> _persistConversationSessions() async {
    final List<_MockSession> snapshot = _sessionItems
        .map((_MockSession item) => item.copyWith())
        .toList(growable: false);

    final Set<String> active = snapshot.map((_MockSession s) => s.id).toSet();
    for (final _MockSession session in snapshot) {
      await _writeSessionFolder(session);
    }

    await _deleteRemovedSessionFolders(active);

    final String encoded = jsonEncode(
      snapshot
          .map((_MockSession item) => item.toJson())
          .toList(growable: false),
    );
    await _secureStorageService.write(_conversationStorageKey, encoded);
    await _syncAssistantTaskExecutionDataSnapshot();
  }

  DateTime? _resolveMessageCreatedAt(_SessionMessage message) {
    final String raw = message.createdAt.trim();
    if (raw.isNotEmpty) {
      final DateTime? parsed = DateTime.tryParse(raw);
      if (parsed != null) {
        return parsed.isUtc ? parsed.toLocal() : parsed;
      }
    }

    final RegExp digitPattern = RegExp(r'(\d{10,18})');
    final Iterable<RegExpMatch> matches = digitPattern.allMatches(message.id);
    if (matches.isNotEmpty) {
      final String digits = matches.last.group(1) ?? '';
      if (digits.isNotEmpty) {
        final int? rawEpoch = int.tryParse(digits);
        if (rawEpoch != null && rawEpoch > 0) {
          int epochMs = rawEpoch;
          if (digits.length >= 16) {
            epochMs = rawEpoch ~/ 1000;
          } else if (digits.length == 10) {
            epochMs = rawEpoch * 1000;
          }
          try {
            return DateTime.fromMillisecondsSinceEpoch(epochMs);
          } catch (_) {
            return null;
          }
        }
      }
    }
    return null;
  }

  List<_SessionMessage> _messagesOnDate(
    List<_SessionMessage> source,
    DateTime date,
  ) {
    final DateTime start = DateTime(date.year, date.month, date.day);
    final DateTime end = start.add(const Duration(days: 1));
    return _messagesInRange(
      source: source,
      startInclusive: start,
      endExclusive: end,
    );
  }

  List<_SessionMessage> _messagesInRange({
    required List<_SessionMessage> source,
    required DateTime startInclusive,
    required DateTime endExclusive,
  }) {
    return source.where((_SessionMessage message) {
      final DateTime? createdAt = _resolveMessageCreatedAt(message);
      if (createdAt == null) return false;
      return !createdAt.isBefore(startInclusive) &&
          createdAt.isBefore(endExclusive);
    }).toList(growable: false);
  }

  Future<int> _clearAssistantRecordsByDate(DateTime date) {
    final DateTime start = DateTime(date.year, date.month, date.day);
    final DateTime end = start.add(const Duration(days: 1));
    return _clearAssistantRecordsByRange(
      startInclusive: start,
      endExclusive: end,
    );
  }

  Future<int> _clearAssistantRecordsByMonth(DateTime date) {
    final DateTime start = DateTime(date.year, date.month, 1);
    final DateTime end = date.month == 12
        ? DateTime(date.year + 1, 1, 1)
        : DateTime(date.year, date.month + 1, 1);
    return _clearAssistantRecordsByRange(
      startInclusive: start,
      endExclusive: end,
    );
  }

  Future<int> _clearAllAssistantRecords() async {
    final int removed = _assistantMessages.length;
    final DateTime now = DateTime.now();
    final String hh = now.hour.toString().padLeft(2, '0');
    final String mm = now.minute.toString().padLeft(2, '0');
    final _SessionMessage welcome = _SessionMessage(
      id: 'assistant_welcome_${now.millisecondsSinceEpoch}',
      role: 'assistant',
      agentId: 'assistant_profile',
      content: 'Assistant is ready. Ask anything.',
      time: '$hh:$mm',
      tokenUsage: 24,
      createdAt: now.toIso8601String(),
    );
    if (mounted) {
      setState(() {
        _assistantMessages
          ..clear()
          ..add(welcome);
        _assistantRenderedMessageIds
          ..clear()
          ..add(welcome.id);
      });
    } else {
      _assistantMessages
        ..clear()
        ..add(welcome);
      _assistantRenderedMessageIds
        ..clear()
        ..add(welcome.id);
    }
    await _persistAssistantMessages();
    return removed;
  }

  Future<int> _clearAssistantRecordsByRange({
    required DateTime startInclusive,
    required DateTime endExclusive,
  }) async {
    int removed = 0;
    final List<_SessionMessage> kept = <_SessionMessage>[];
    for (final _SessionMessage message in _assistantMessages) {
      final DateTime? createdAt = _resolveMessageCreatedAt(message);
      if (createdAt != null &&
          !createdAt.isBefore(startInclusive) &&
          createdAt.isBefore(endExclusive)) {
        removed++;
        continue;
      }
      kept.add(message);
    }
    if (removed == 0) return 0;
    if (kept.isEmpty) {
      final DateTime now = DateTime.now();
      final String hh = now.hour.toString().padLeft(2, '0');
      final String mm = now.minute.toString().padLeft(2, '0');
      kept.add(
        _SessionMessage(
          id: 'assistant_welcome_${now.millisecondsSinceEpoch}',
          role: 'assistant',
          agentId: 'assistant_profile',
          content: 'Assistant is ready. Ask anything.',
          time: '$hh:$mm',
          tokenUsage: 24,
          createdAt: now.toIso8601String(),
        ),
      );
    }
    if (mounted) {
      setState(() {
        _assistantMessages
          ..clear()
          ..addAll(kept);
        _assistantRenderedMessageIds
          ..clear()
          ..addAll(kept.map((_SessionMessage item) => item.id));
      });
    } else {
      _assistantMessages
        ..clear()
        ..addAll(kept);
      _assistantRenderedMessageIds
        ..clear()
        ..addAll(kept.map((_SessionMessage item) => item.id));
    }
    await _persistAssistantMessages();
    return removed;
  }

  Future<int> _clearCurrentSessionRecordsByDate(DateTime date) {
    final DateTime start = DateTime(date.year, date.month, date.day);
    final DateTime end = start.add(const Duration(days: 1));
    return _clearCurrentSessionRecordsByRange(
      startInclusive: start,
      endExclusive: end,
    );
  }

  Future<int> _clearCurrentSessionRecordsByMonth(DateTime date) {
    final DateTime start = DateTime(date.year, date.month, 1);
    final DateTime end = date.month == 12
        ? DateTime(date.year + 1, 1, 1)
        : DateTime(date.year, date.month + 1, 1);
    return _clearCurrentSessionRecordsByRange(
      startInclusive: start,
      endExclusive: end,
    );
  }

  Future<int> _clearAllCurrentSessionRecords() async {
    if (_sessionItems.isEmpty) return 0;
    final int index = _selectedConversation.clamp(0, _sessionItems.length - 1);
    final _MockSession session = _sessionItems[index];
    final int removed = session.messages.length;
    final _MockSession updated = session.copyWith(
      messages: const <_SessionMessage>[],
      thoughtSteps: const <_ThoughtStep>[],
      orchestratorIntent: '',
      orchestratorChain: '',
    );
    if (mounted) {
      setState(() {
        _sessionItems[index] = updated;
      });
    } else {
      _sessionItems[index] = updated;
    }
    await _persistConversationSessions();
    return removed;
  }

  Future<int> _clearCurrentSessionRecordsByRange({
    required DateTime startInclusive,
    required DateTime endExclusive,
  }) async {
    if (_sessionItems.isEmpty) return 0;
    final int index = _selectedConversation.clamp(0, _sessionItems.length - 1);
    final _MockSession session = _sessionItems[index];
    int removed = 0;
    final List<_SessionMessage> kept = <_SessionMessage>[];
    for (final _SessionMessage message in session.messages) {
      final DateTime? createdAt = _resolveMessageCreatedAt(message);
      if (createdAt != null &&
          !createdAt.isBefore(startInclusive) &&
          createdAt.isBefore(endExclusive)) {
        removed++;
        continue;
      }
      kept.add(message);
    }
    if (removed == 0) return 0;
    final _MockSession updated = session.copyWith(
      messages: kept,
      thoughtSteps: const <_ThoughtStep>[],
      orchestratorIntent: '',
      orchestratorChain: '',
    );
    if (mounted) {
      setState(() {
        _sessionItems[index] = updated;
      });
    } else {
      _sessionItems[index] = updated;
    }
    await _persistConversationSessions();
    return removed;
  }

  Future<void> _writeSessionFolder(_MockSession session) async {
    final Directory dir = await _sessionDir(session.id);
    final File sessionFile =
        File('${dir.path}${Platform.pathSeparator}session.json');
    final File agentsFile =
        File('${dir.path}${Platform.pathSeparator}agents.json');
    final File messagesFile =
        File('${dir.path}${Platform.pathSeparator}messages.json');
    final File stepsFile =
        File('${dir.path}${Platform.pathSeparator}steps.json');

    final Map<String, dynamic> sessionData = <String, dynamic>{
      'schema_version': '1.0.0',
      'id': session.id,
      'title': session.title,
      'conversationStyle': session.conversationStyle,
      'orchestratorAgentId': session.orchestratorAgentId,
      'orchestratorIntent': session.orchestratorIntent,
      'orchestratorChain': session.orchestratorChain,
      'flowLinks': session.flowLinks
          .map((_FlowLinkDraft item) => item.toJson())
          .toList(growable: false),
      'flowPositions': <String, dynamic>{
        for (final MapEntry<String, Offset> entry
            in session.flowPositions.entries)
          entry.key: <String, dynamic>{
            'dx': entry.value.dx,
            'dy': entry.value.dy
          },
      },
      'runtimeRefs': <String, dynamic>{
        'messagesFile': 'messages.json',
        'stepsFile': 'steps.json',
      },
      'updatedAt': DateTime.now().toIso8601String(),
    };

    final List<Map<String, dynamic>> agentsData = session.agents
        .map((_SessionAgent item) => item.toJson())
        .toList(growable: false);
    final List<Map<String, dynamic>> messagesData = session.messages
        .map((_SessionMessage item) => item.toJson())
        .toList(growable: false);
    final Map<String, dynamic> stepsData = <String, dynamic>{
      'schema_version': '1.0.0',
      'orchestratorIntent': session.orchestratorIntent,
      'orchestratorChain': session.orchestratorChain,
      'thoughtSteps': session.thoughtSteps
          .map((_ThoughtStep item) => item.toJson())
          .toList(growable: false),
      'updatedAt': DateTime.now().toIso8601String(),
    };

    await _writeJsonAtomic(sessionFile, sessionData);
    await _writeJsonAtomic(agentsFile, agentsData);
    await _writeJsonAtomic(messagesFile, messagesData);
    await _writeJsonAtomic(stepsFile, stepsData);
  }

  Future<void> _writeJsonAtomic(File target, Object payload) async {
    final File tmp = File('${target.path}.tmp');
    await tmp.writeAsString(jsonEncode(payload), flush: true);
    if (await target.exists()) {
      await target.delete();
    }
    await tmp.rename(target.path);
  }

  Future<void> _deleteRemovedSessionFolders(
      Set<String> activeSessionIds) async {
    final Directory root = await _conversationRootDir();
    final List<FileSystemEntity> entities = await root.list().toList();
    for (final FileSystemEntity entity in entities) {
      if (entity is! Directory) continue;
      final String name = entity.path.split(Platform.pathSeparator).last;
      final bool shouldKeep = activeSessionIds.any(
        (String id) => id.replaceAll(RegExp(r'[^A-Za-z0-9_\-]'), '_') == name,
      );
      if (!shouldKeep) {
        await entity.delete(recursive: true);
      }
    }
  }

  Future<void> _loadModelChannels() async {
    if (mounted) {
      setState(() {
        _loadingModelChannels = true;
      });
    }

    final String? raw =
        await _secureStorageService.read(_modelChannelStorageKey);
    List<_ModelChannel> channels = <_ModelChannel>[];

    if (raw == null || raw.isEmpty) {
      channels = <_ModelChannel>[];
    } else {
      try {
        final dynamic decoded = jsonDecode(raw);
        if (decoded is! List<dynamic>) {
          channels = <_ModelChannel>[];
        } else {
          channels = decoded
              .whereType<Map<dynamic, dynamic>>()
              .map(
                (Map<dynamic, dynamic> entry) => _ModelChannel.fromJson(
                  entry.map(
                    (dynamic key, dynamic value) =>
                        MapEntry<String, dynamic>(key.toString(), value),
                  ),
                ),
              )
              .where(
                (_ModelChannel item) =>
                    item.id.trim().isNotEmpty && item.name.trim().isNotEmpty,
              )
              .toList(growable: false);
        }
      } catch (_) {
        channels = <_ModelChannel>[];
      }
    }

    if (!mounted) return;
    setState(() {
      _modelChannels = channels;
      _loadingModelChannels = false;
    });
    unawaited(_syncAiDrivenModelWithChannels());
  }

  Future<void> _persistModelChannels() async {
    final String encoded = jsonEncode(
      _modelChannels
          .map((_ModelChannel item) => item.toJson())
          .toList(growable: false),
    );
    await _secureStorageService.write(_modelChannelStorageKey, encoded);
    unawaited(_syncAiDrivenModelWithChannels());
    await _syncAssistantModelDataSnapshot();
  }

  String _modelChannelApiKeyStorage(String channelId) {
    return 'ai.model.channel.api_key.$channelId';
  }

  Future<void> _saveModelChannelApiKey(String channelId, String apiKey) {
    final String trimmed = apiKey.trim();
    if (trimmed.isEmpty) {
      return _secureStorageService
          .delete(_modelChannelApiKeyStorage(channelId));
    }
    return _secureStorageService.write(
        _modelChannelApiKeyStorage(channelId), trimmed);
  }

  Future<String?> _readModelChannelApiKey(String channelId) {
    return _secureStorageService.read(_modelChannelApiKeyStorage(channelId));
  }

  Future<void> _deleteModelChannelApiKey(String channelId) {
    return _secureStorageService.delete(_modelChannelApiKeyStorage(channelId));
  }
}

class _DataHomeAggregate {
  const _DataHomeAggregate({
    required this.fileCount,
    required this.directoryCount,
    required this.totalBytes,
  });

  final int fileCount;
  final int directoryCount;
  final int totalBytes;
}
