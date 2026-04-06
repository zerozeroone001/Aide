part of '../../home_page.dart';

mixin _HomeStateStore on State<HomePage> {
  String status = 'service loading...';
  bool _sidebarCollapsed = false;
  int _selectedMenu = 0;
  int _selectedConversation = 0;
  final TextEditingController _chatInputController = TextEditingController();
  final ScrollController _chatScrollController = ScrollController();
  final TextEditingController _assistantInputController =
      TextEditingController();
  final ScrollController _assistantScrollController = ScrollController();
  final GlobalKey<FormState> _settingsFormKey = GlobalKey<FormState>();
  final TextEditingController _nicknameController = TextEditingController(
    text: 'System Admin',
  );
  final TextEditingController _emailController = TextEditingController(
    text: 'ops@aide.local',
  );
  final TextEditingController _currentPasswordController =
      TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  final AiProviderSettingsStore _aiProviderSettingsStore =
      AiProviderSettingsStore();
  final AiGatewayService _aiGatewayService = AiGatewayService();
  final SecureStorageService _secureStorageService = SecureStorageService();
  final TextEditingController _aiBaseUrlController = TextEditingController();
  final TextEditingController _aiModelController = TextEditingController();
  final TextEditingController _aiApiKeyController = TextEditingController();
  Map<AiProviderType, AiProviderConfig> _aiProviderConfigs =
      <AiProviderType, AiProviderConfig>{
    for (final AiProviderType type in AiProviderType.values)
      type: AiProviderConfig.defaults(type),
  };
  AiProviderType _selectedAiProvider = AiProviderType.openai;
  bool _aiAutomationEnabled = false;
  bool _savingAiSettings = false;
  static const String _modelChannelStorageKey = 'ai.model.channels';
  List<_ModelChannel> _modelChannels = <_ModelChannel>[];
  bool _loadingModelChannels = false;
  final Set<String> _testingModelKeys = <String>{};
  final Set<String> _chatThoughtExpandedMessageIds = <String>{};
  final Set<String> _assistantThoughtExpandedMessageIds = <String>{};
  final List<_PendingAttachment> _pendingAttachments = <_PendingAttachment>[];
  final List<_PendingAttachment> _assistantPendingAttachments =
      <_PendingAttachment>[];
  bool _sendingChatMessage = false;
  bool _sendingAssistantMessage = false;
  final TextEditingController _assistantNicknameController =
      TextEditingController(text: 'Aide Assistant');
  final TextEditingController _assistantIdentityController =
      TextEditingController(
          text:
              'A dedicated AI assistant for planning, execution and delivery');
  final TextEditingController _assistantAppearanceController =
      TextEditingController(
          text: 'Short hair, dark hoodie, minimalist desk style');
  final TextEditingController _assistantPersonalityController =
      TextEditingController(
          text:
              'Calm, practical, detail-oriented and honest about uncertainty');
  final TextEditingController _assistantStyleController = TextEditingController(
      text: 'Professional, direct, conclusion first, details next');
  final TextEditingController _assistantSystemPromptController =
      TextEditingController(
          text:
              'Always provide a concrete answer first. Keep assumptions explicit. Prefer actionable steps and runnable outputs when coding is requested.');
  final FocusNode _assistantInputFocusNode = FocusNode();
  String _assistantChannelId = '';
  String _assistantModel = '';
  Uint8List? _assistantAvatarBytes;
  final List<_SessionMessage> _assistantMessages = <_SessionMessage>[];
  bool _savingAssistantProfile = false;
  bool _assistantProfilePanelCollapsed = true;
  String _assistantStreamingMessageId = '';
  int _assistantSpeakingFrame = 0;
  Timer? _assistantSpeakingTimer;
  bool _assistantInitialScrollPending = true;
  final Set<String> _assistantRenderedMessageIds = <String>{};
  Map<String, String> _assistantWritableDirs = <String, String>{};
  String _assistantWorkspaceRootPath = '';
  final GlobalKey _avatarAnchorKey = GlobalKey();
  late final List<_MockSession> _sessionItems;
  late final List<_TaskItem> _taskItems;
  late final List<_ModelVendor> _modelVendorItems;
  late List<_ModelMonitorItem> _modelMonitorItems;
  late List<_SkillItem> _skillItems;
  bool _importingSkill = false;
  int _skillTabIndex = 0;
  _SkillImportPreview? _lastSkillPreview;
  final TextEditingController _skillPromptController = TextEditingController();
  final TextEditingController _skillNameController = TextEditingController();
  final TextEditingController _skillDescriptionController =
      TextEditingController();
  final TextEditingController _skillWorkflowController =
      TextEditingController();
  bool _creatingSkillDraft = false;
  bool _draftHasScripts = true;
  bool _draftHasReferences = true;
  bool _draftHasAssets = false;
  _SkillSource _skillDraftSource = _SkillSource.visual;
  String _editingSkillOriginalName = '';
  String _skillPreviewMarkdown = '';
  String _skillAnalysisSummary = '';
  final List<_SkillDraftFile> _draftFiles = <_SkillDraftFile>[];
  String _selectedDraftFilePath = '';
  final TextEditingController _draftFileContentController =
      TextEditingController();
  bool _updatingDraftFileContent = false;
  DateTime _dashboardUpdatedAt = DateTime(2026, 3, 27, 10, 20);
  _DashboardStatsSnapshot? _dashboardStats;
  final List<_DashboardTokenLogEntry> _dashboardTokenLogs =
      <_DashboardTokenLogEntry>[];
  bool _loadingDashboardStats = false;
  String _dashboardStatsError = '';
  _SystemMonitorSnapshot _systemMonitor = _SystemMonitorSnapshot.empty();
  bool _loadingSystemMonitor = false;
  String _systemMonitorError = '';
  Timer? _systemMonitorTimer;
  final DateTime _appStartedAt = DateTime.now();
  _TokenUsageGranularity _tokenUsageGranularity = _TokenUsageGranularity.minute;
  bool _checkingModelHealth = false;
  int? _hoveredPieSliceIndex;
  String? _hoveredModelCardKey;
  Uint8List? _settingsAvatarBytes;
  bool _savingSettings = false;
  bool _showCurrentPassword = false;
  bool _showNewPassword = false;
  bool _showConfirmPassword = false;
  int _settingsTabIndex = 0;
  bool _loadingDataHomeFiles = false;
  bool _dataHomeFileTruncated = false;
  String _dataHomeRootPath = '';
  String _dataHomeFileError = '';
  DateTime? _dataHomeFilesUpdatedAt;
  final List<_DataHomeFileEntry> _dataHomeFileEntries = <_DataHomeFileEntry>[];
  bool _executionPanelCollapsed = false;
  bool _chatInitialScrollPending = true;
  String _chatStreamingMessageId = '';
  final Set<String> _chatStreamingMessageIds = <String>{};
  int _chatStreamNonce = 0;
  int _assistantStreamNonce = 0;
  HomeThemeStyle _currentTheme = homeThemeStyles.first;

  void _setHoveredModelCardKey(String? key) {
    if (_hoveredModelCardKey == key) {
      return;
    }
    setState(() => _hoveredModelCardKey = key);
  }

  List<_MockSession> get _sessions => _sessionItems;

  _MockSession get _activeSession {
    final int index = _selectedConversation.clamp(0, _sessions.length - 1);
    return _sessions[index];
  }

  AiProviderConfig get _currentAiConfig =>
      _aiProviderConfigs[_selectedAiProvider] ??
      AiProviderConfig.defaults(_selectedAiProvider);

  List<String> get _conversations =>
      _sessions.map((s) => s.title).toList(growable: false);

  List<_MessageImageAttachment> _safeMessageImageAttachments(
    _SessionMessage message,
  ) {
    try {
      final dynamic raw = (message as dynamic).imageAttachments;
      if (raw is List<_MessageImageAttachment>) {
        return raw;
      }
      if (raw is List) {
        return raw.whereType<_MessageImageAttachment>().toList(growable: false);
      }
    } catch (_) {
      // Older hot-reloaded instances may not have this field initialized.
    }
    return const <_MessageImageAttachment>[];
  }

  List<_ChatMessage> get _chatMessages {
    final Map<String, _SessionAgent> agents = <String, _SessionAgent>{
      for (final _SessionAgent agent in _activeSession.agents) agent.id: agent,
    };
    return _activeSession.messages.map((_SessionMessage message) {
      if (message.role == 'user') {
        return _ChatMessage(
          role: message.role,
          content: message.content,
          time: message.time,
          model: 'user',
          provider: 'user',
          agentName: 'User',
          avatar: 'U',
          avatarImageBytes: null,
          tokenCount: message.tokenUsage,
          imageAttachments: _safeMessageImageAttachments(message),
        );
      }
      final _SessionAgent? owner = agents[message.agentId];
      return _ChatMessage(
        role: message.role,
        content: message.content,
        time: message.time,
        model: owner?.model ?? 'assistant',
        provider: owner?.provider ?? '',
        agentName: owner?.name ?? 'Assistant',
        avatar: owner?.avatar ?? 'A',
        avatarImageBytes: owner?.avatarImageBytes,
        tokenCount: message.tokenUsage,
        imageAttachments: _safeMessageImageAttachments(message),
      );
    }).toList(growable: false);
  }

  List<_ChatMessage> get _assistantChatMessages {
    final String nickname = _assistantNicknameController.text.trim().isEmpty
        ? 'Assistant'
        : _assistantNicknameController.text.trim();
    final String avatar = nickname.substring(0, 1).toUpperCase();

    return _assistantMessages.map((_SessionMessage message) {
      if (message.role == 'user') {
        return _ChatMessage(
          role: message.role,
          content: message.content,
          time: message.time,
          model: 'user',
          provider: 'user',
          agentName: 'User',
          avatar: 'U',
          avatarImageBytes: null,
          tokenCount: message.tokenUsage,
          imageAttachments: _safeMessageImageAttachments(message),
        );
      }

      return _ChatMessage(
        role: message.role,
        content: message.content,
        time: message.time,
        model: _assistantModel,
        provider: _assistantChannelId,
        agentName: nickname,
        avatar: avatar,
        avatarImageBytes: _assistantAvatarBytes,
        tokenCount: message.tokenUsage,
        imageAttachments: _safeMessageImageAttachments(message),
      );
    }).toList(growable: false);
  }

  _SessionAgent? get _activeOrchestratorAgent {
    if (_activeSession.agents.isEmpty) return null;
    final String orchestratorId = _activeSession.orchestratorAgentId.trim();
    if (orchestratorId.isEmpty) return null;
    for (final _SessionAgent agent in _activeSession.agents) {
      if (agent.id == orchestratorId) {
        return agent;
      }
    }
    return null;
  }

  bool get _activeSessionHasOrchestrator {
    final String orchestratorId = _activeSession.orchestratorAgentId.trim();
    if (orchestratorId.isEmpty) return false;
    return _activeSession.agents.any(
      (_SessionAgent item) => item.id == orchestratorId,
    );
  }

  String get _orchestratorPanelTitle {
    final _SessionAgent? agent = _activeOrchestratorAgent;
    if (agent == null) return 'Main Agent';
    return 'Main Agent · ${agent.name}';
  }

  String get _orchestratorIntentText {
    final String text = _activeSession.orchestratorIntent.trim();
    if (text.isNotEmpty) return text;
    return 'Waiting for the next user request.';
  }

  String get _orchestratorChainText {
    final String text = _activeSession.orchestratorChain.trim();
    if (text.isNotEmpty) return text;
    return 'No orchestration chain has been generated yet.';
  }

  List<_ThoughtStep> get _orchestratorSteps => _activeSession.thoughtSteps;
}

class _DataHomeFileEntry {
  const _DataHomeFileEntry({
    required this.relativePath,
    required this.isDirectory,
    required this.sizeBytes,
    required this.modifiedAt,
    required this.depth,
  });

  final String relativePath;
  final bool isDirectory;
  final int sizeBytes;
  final DateTime modifiedAt;
  final int depth;
}
