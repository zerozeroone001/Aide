part of '../../../home_page.dart';

const Set<String> _imageExtensions = <String>{
  'png',
  'jpg',
  'jpeg',
  'gif',
  'bmp',
  'webp',
  'svg',
};

IconData _fileIconForExtension(String extension) {
  if (const <String>{'doc', 'docx'}.contains(extension)) {
    return Icons.description_outlined;
  }
  if (const <String>{'xls', 'xlsx', 'csv'}.contains(extension)) {
    return Icons.table_chart_outlined;
  }
  if (extension == 'pdf') return Icons.picture_as_pdf_outlined;
  if (const <String>{'txt', 'log'}.contains(extension)) {
    return Icons.subject_outlined;
  }
  if (const <String>{'zip', 'rar', '7z', 'tar', 'gz'}.contains(extension)) {
    return Icons.archive_outlined;
  }
  if (const <String>{'md', 'markdown'}.contains(extension)) {
    return Icons.article_outlined;
  }
  return Icons.insert_drive_file_outlined;
}

Color _fileIconColorForExtension(HomeThemeStyle theme, String extension) {
  if (const <String>{'doc', 'docx'}.contains(extension)) {
    return const Color(0xFF3F7BD9);
  }
  if (const <String>{'xls', 'xlsx', 'csv'}.contains(extension)) {
    return const Color(0xFF2E9A62);
  }
  if (extension == 'pdf') return const Color(0xFFE06464);
  if (const <String>{'txt', 'log'}.contains(extension)) {
    return const Color(0xFF7F8A9A);
  }
  if (const <String>{'zip', 'rar', '7z', 'tar', 'gz'}.contains(extension)) {
    return const Color(0xFFB88850);
  }
  if (const <String>{'md', 'markdown'}.contains(extension)) {
    return const Color(0xFF9A73C9);
  }
  return theme.textSub;
}

class _ThinkTagExtractResult {
  const _ThinkTagExtractResult({
    required this.thinkText,
    required this.visibleText,
  });

  final String thinkText;
  final String visibleText;
}

_ThinkTagExtractResult _extractThinkTagContent(String raw) {
  final String source = raw;
  final RegExp completeThinkTag =
      RegExp(r'<think\b[^>]*>([\s\S]*?)</think>', caseSensitive: false);
  final List<String> thinkParts = <String>[];

  String visible = source.replaceAllMapped(completeThinkTag, (Match match) {
    final String inner = (match.group(1) ?? '').trim();
    if (inner.isNotEmpty) {
      thinkParts.add(inner);
    }
    return '';
  });

  final String lower = visible.toLowerCase();
  final int openIndex = lower.indexOf('<think');
  if (openIndex >= 0) {
    final int tagEnd = visible.indexOf('>', openIndex);
    if (tagEnd >= 0) {
      final String trailing = visible.substring(tagEnd + 1).trim();
      if (trailing.isNotEmpty) {
        thinkParts.add(trailing);
      }
      visible = visible.substring(0, openIndex);
    } else {
      visible = visible.substring(0, openIndex);
    }
  }

  final String normalizedVisible =
      visible.replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
  final String normalizedThink = thinkParts
      .map((String item) => item.trim())
      .where((String item) => item.isNotEmpty)
      .join('\n\n')
      .trim();

  return _ThinkTagExtractResult(
    thinkText: normalizedThink,
    visibleText: normalizedVisible,
  );
}

class _OrchestratorStatusOrb extends StatefulWidget {
  const _OrchestratorStatusOrb({
    required this.active,
    this.size = 32,
  });

  final bool active;
  final double size;

  @override
  State<_OrchestratorStatusOrb> createState() => _OrchestratorStatusOrbState();
}

class _OrchestratorStatusOrbState extends State<_OrchestratorStatusOrb>
    with TickerProviderStateMixin {
  static const Color _idleGray = Color(0xFF97A1AF);
  static const List<Color> _palette = <Color>[
    Color(0xFF49D5FF),
    Color(0xFF7CF29A),
    Color(0xFFFFD66B),
    Color(0xFFFF7A8B),
    Color(0xFFA68CFF),
  ];

  late final AnimationController _mixController;
  late final AnimationController _activeController;

  @override
  void initState() {
    super.initState();
    _mixController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );
    _activeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
      reverseDuration: const Duration(milliseconds: 1100),
    );
    _activeController.addStatusListener((AnimationStatus status) {
      if (status == AnimationStatus.dismissed && !widget.active) {
        _mixController.stop();
      }
    });
    if (widget.active) {
      _mixController.repeat();
      _activeController.value = 1;
    }
  }

  @override
  void didUpdateWidget(covariant _OrchestratorStatusOrb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active == oldWidget.active) return;
    if (widget.active) {
      _mixController.repeat();
      _activeController.forward();
      return;
    }
    _activeController.reverse();
  }

  @override
  void dispose() {
    _mixController.dispose();
    _activeController.dispose();
    super.dispose();
  }

  Color _mixedColor(double phase) {
    double r = 0;
    double g = 0;
    double b = 0;
    double total = 0;
    for (int i = 0; i < _palette.length; i++) {
      final Color color = _palette[i];
      final double weight =
          0.2 + 0.8 * (0.5 + 0.5 * math.sin(phase * math.pi * 2 + i * 1.37));
      r += color.r * weight;
      g += color.g * weight;
      b += color.b * weight;
      total += weight;
    }
    final int red = (((r / total).clamp(0.0, 1.0)) * 255).round();
    final int green = (((g / total).clamp(0.0, 1.0)) * 255).round();
    final int blue = (((b / total).clamp(0.0, 1.0)) * 255).round();
    return Color.fromARGB(255, red, green, blue);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge(
        <Listenable>[_mixController, _activeController],
      ),
      builder: (BuildContext context, Widget? child) {
        final double intensity =
            Curves.easeOutCubic.transform(_activeController.value);
        final double phase = _mixController.value;
        final Color mixedA = _mixedColor(phase);
        final Color mixedB = _mixedColor((phase + 0.33) % 1.0);
        final Color mixedC = _mixedColor((phase + 0.66) % 1.0);

        final Color c1 = Color.lerp(_idleGray, mixedA, intensity)!;
        final Color c2 = Color.lerp(_idleGray, mixedB, intensity)!;
        final Color c3 = Color.lerp(_idleGray, mixedC, intensity)!;
        final Color glow = Color.lerp(_idleGray, mixedB, intensity)!.withValues(
          alpha: 0.12 + 0.38 * intensity,
        );

        return Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              center: const Alignment(-0.25, -0.32),
              radius: 1.05,
              colors: <Color>[
                Colors.white.withValues(alpha: 0.42 + 0.2 * intensity),
                c1,
                c2.withValues(alpha: 0.96),
                c3.withValues(alpha: 0.95),
              ],
              stops: const <double>[0.05, 0.43, 0.76, 1],
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: glow,
                blurRadius: 6 + 12 * intensity,
                spreadRadius: 0.4 + 1.8 * intensity,
              ),
            ],
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.24 + 0.34 * intensity),
              width: 0.9,
            ),
          ),
        );
      },
    );
  }
}

extension _HomeChatSection on _HomePageState {
  Widget _buildChatPage(HomeThemeStyle theme) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool showExecutionPanel = _activeSessionHasOrchestrator;
        final double expandedWidth = constraints.maxWidth < 960 ? 280 : 320;
        return Row(
          children: <Widget>[
            Expanded(child: _buildChatMainPanel(theme)),
            if (showExecutionPanel) ...<Widget>[
              const SizedBox(width: 12),
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                width: _executionPanelCollapsed ? 46 : expandedWidth,
                child: _buildExecutionPanel(theme),
              ),
            ],
          ],
        );
      },
    );
  }

  String _chatMessageMeta(_ChatMessage message) {
    if (message.role == 'user') {
      return '${message.time} | Token ${message.tokenCount}';
    }
    final String channelName = _resolveChannelName(message.provider);
    final String model =
        message.model.trim().isEmpty ? 'unknown' : message.model.trim();
    return '${message.time} | $channelName-$model | Token ${message.tokenCount}';
  }

  String _resolveChannelName(String provider) {
    final String value = provider.trim();
    if (value.isEmpty) return 'default';
    for (final _ModelChannel item in _modelChannels) {
      if (item.id == value && item.name.trim().isNotEmpty) {
        return item.name.trim();
      }
    }
    return value;
  }

  Widget _buildChatMainPanel(HomeThemeStyle theme) {
    if (_chatInitialScrollPending) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _jumpChatToBottom(retries: 12);
      });
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: theme.popupBg,
        border: Border.all(color: theme.panelEdge),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: <Widget>[
          Expanded(
            child: SelectionArea(
              child: ListView.builder(
                controller: _chatScrollController,
                reverse: true,
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                itemCount: _chatMessages.length,
                itemBuilder: (BuildContext context, int index) {
                  final int dataIndex = _chatMessages.length - 1 - index;
                  final _ChatMessage message = _chatMessages[dataIndex];
                  final String messageId =
                      dataIndex < _activeSession.messages.length
                          ? _activeSession.messages[dataIndex].id
                          : '';
                  final bool fromUser = message.role == 'user';
                  final _ThinkTagExtractResult parsedContent =
                      _extractThinkTagContent(message.content);
                  final String messageText = parsedContent.visibleText;
                  final bool speakingNow = !fromUser &&
                      messageText.trim().isEmpty &&
                      _chatStreamingMessageIds.contains(messageId);
                  final String thoughtText = parsedContent.thinkText;
                  final String thoughtKey =
                      messageId.trim().isEmpty ? 'chat_$dataIndex' : messageId;
                  return Align(
                    alignment:
                        fromUser ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: Column(
                        crossAxisAlignment: fromUser
                            ? CrossAxisAlignment.end
                            : CrossAxisAlignment.start,
                        children: <Widget>[
                          _buildChatAvatar(theme, message, fromUser),
                          const SizedBox(height: 8),
                          if (!fromUser && thoughtText.isNotEmpty) ...<Widget>[
                            _buildChatThoughtPreview(
                              theme: theme,
                              thoughtKey: thoughtKey,
                              thoughtText: thoughtText,
                              fromUser: fromUser,
                            ),
                            const SizedBox(height: 6),
                          ],
                          Container(
                            margin: EdgeInsets.only(
                              left: fromUser ? 0 : 40,
                              right: fromUser ? 40 : 0,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: fromUser
                                  ? theme.accentColor.withValues(alpha: 0.2)
                                  : theme.panelColor,
                              border: Border.all(color: theme.panelEdge),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: speakingNow
                                ? _buildAssistantSpeakingIndicator(theme)
                                : _buildMessageBodyContent(
                                    theme: theme,
                                    messageText: messageText,
                                    imageAttachments: message.imageAttachments,
                                  ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            margin: EdgeInsets.only(
                              left: fromUser ? 0 : 40,
                              right: fromUser ? 40 : 0,
                            ),
                            child: SelectableText(
                              _chatMessageMeta(message),
                              textAlign:
                                  fromUser ? TextAlign.right : TextAlign.left,
                              style: TextStyle(
                                color: theme.textSub,
                                fontSize: 11,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          _buildChatInputBar(theme),
        ],
      ),
    );
  }

  Widget _buildChatThoughtPreview({
    required HomeThemeStyle theme,
    required String thoughtKey,
    required String thoughtText,
    required bool fromUser,
  }) {
    final bool expanded = _chatThoughtExpandedMessageIds.contains(thoughtKey);
    return Container(
      margin: EdgeInsets.only(
        left: fromUser ? 0 : 40,
        right: fromUser ? 40 : 0,
      ),
      child: InkWell(
        onTap: () {
          setState(() {
            if (expanded) {
              _chatThoughtExpandedMessageIds.remove(thoughtKey);
            } else {
              _chatThoughtExpandedMessageIds.add(thoughtKey);
            }
          });
        },
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: theme.panelColor.withValues(alpha: 0.72),
            border: Border.all(color: theme.panelEdge),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(
                Icons.psychology_alt_outlined,
                size: 14,
                color: theme.textSub,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  thoughtText,
                  maxLines: expanded ? null : 1,
                  overflow:
                      expanded ? TextOverflow.visible : TextOverflow.ellipsis,
                  style: TextStyle(
                    color: theme.textSub,
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                expanded
                    ? Icons.expand_less_rounded
                    : Icons.expand_more_rounded,
                size: 16,
                color: theme.textSub,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChatInputBar(HomeThemeStyle theme) {
    final bool canSend = _chatInputController.text.trim().isNotEmpty ||
        _pendingAttachments.isNotEmpty;
    final bool canInteract = !_sendingChatMessage;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
      decoration: BoxDecoration(
        color: theme.panelColor,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12)),
      ),
      child: Align(
        alignment: Alignment.center,
        child: SizedBox(
          width: 940,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: theme.popupBg,
              border: Border.all(color: theme.panelEdge.withValues(alpha: 0.7)),
              borderRadius: BorderRadius.circular(28),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (_pendingAttachments.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _pendingAttachments
                          .map(
                            (_PendingAttachment attachment) =>
                                _buildAttachmentChip(theme, attachment),
                          )
                          .toList(growable: false),
                    ),
                  ),
                ],
                Row(
                  children: <Widget>[
                    IconButton(
                      onPressed: canInteract ? _pickChatAttachment : null,
                      icon: Icon(Icons.add_rounded,
                          color: theme.textSub, size: 20),
                    ),
                    Expanded(
                      child: TextField(
                        controller: _chatInputController,
                        minLines: 1,
                        maxLines: 4,
                        textInputAction: TextInputAction.send,
                        onChanged: (_) => setState(() {}),
                        onSubmitted: (_) {
                          if (canInteract) _sendChatMessage();
                        },
                        style: TextStyle(
                          color: theme.textMain,
                          fontSize: 15,
                          fontWeight: FontWeight.w400,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Type your question and press Enter',
                          hintStyle: TextStyle(
                            color: theme.textSub.withValues(alpha: 0.95),
                            fontSize: 15,
                            fontWeight: FontWeight.w400,
                          ),
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () {},
                      icon: Icon(
                        Icons.mic_none_rounded,
                        size: 18,
                        color: theme.textSub.withValues(alpha: 0.95),
                      ),
                    ),
                    IconButton(
                      onPressed:
                          canSend && canInteract ? _sendChatMessage : null,
                      style: IconButton.styleFrom(
                        backgroundColor: canSend && canInteract
                            ? theme.accentColor
                            : theme.panelEdge.withValues(alpha: 0.35),
                      ),
                      icon: Icon(
                        Icons.arrow_upward_rounded,
                        size: 20,
                        color: theme.frameColor.computeLuminance() > 0.5
                            ? const Color(0xFF101214)
                            : Colors.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAttachmentChip(
      HomeThemeStyle theme, _PendingAttachment attachment) {
    final IconData fileIcon = _fileIconForExtension(attachment.extension);
    final Color fileIconColor =
        _fileIconColorForExtension(theme, attachment.extension);
    return Container(
      constraints: const BoxConstraints(maxWidth: 168),
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: theme.panelColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: theme.panelEdge),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (attachment.isImage && attachment.bytes != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.memory(
                attachment.bytes!,
                width: 156,
                height: 88,
                fit: BoxFit.cover,
              ),
            )
          else
            Container(
              height: 88,
              width: 156,
              decoration: BoxDecoration(
                color: theme.popupBg,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: theme.panelEdge),
              ),
              alignment: Alignment.center,
              child: Icon(fileIcon, size: 28, color: fileIconColor),
            ),
          const SizedBox(height: 6),
          Row(
            children: <Widget>[
              Icon(
                attachment.isImage ? Icons.image_outlined : fileIcon,
                size: 14,
                color: attachment.isImage ? theme.textSub : fileIconColor,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  attachment.name,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: theme.textMain,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              InkWell(
                onTap: () {
                  setState(() {
                    _pendingAttachments.remove(attachment);
                  });
                },
                borderRadius: BorderRadius.circular(10),
                child:
                    Icon(Icons.close_rounded, size: 14, color: theme.textSub),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _pickChatAttachment() async {
    final FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      allowMultiple: true,
      withData: true,
    );
    if (result == null || result.files.isEmpty || !mounted) return;
    final List<_PendingAttachment> next = <_PendingAttachment>[];
    for (final PlatformFile file in result.files) {
      final String extension = (file.extension ?? '').trim().toLowerCase();
      final bool isImage = _imageExtensions.contains(extension);
      Uint8List? bytes = file.bytes;
      if (bytes == null && file.path != null) {
        try {
          bytes = await File(file.path!).readAsBytes();
        } catch (_) {
          bytes = null;
        }
      }
      if (isImage && bytes != null && bytes.isNotEmpty) {
        bytes = _sanitizePngIccProfile(bytes);
      }
      next.add(
        _PendingAttachment(
          name: file.name,
          bytes: bytes,
          extension: extension,
          isImage: isImage,
        ),
      );
    }
    setState(() {
      _pendingAttachments.addAll(next);
    });
  }

  void _scrollChatToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_chatScrollController.hasClients) return;
      if (_chatInitialScrollPending) {
        _jumpChatToBottom(retries: 4);
        return;
      }
      final double target = _chatScrollController.position.minScrollExtent;
      final double current = _chatScrollController.position.pixels;
      if ((target - current).abs() <= 1) {
        return;
      }
      _chatScrollController.animateTo(
        target,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  void _jumpChatToBottom({int retries = 0}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_chatScrollController.hasClients) {
        if (retries > 0) {
          Future<void>.delayed(
            const Duration(milliseconds: 16),
            () => _jumpChatToBottom(retries: retries - 1),
          );
        }
        return;
      }
      final double target = _chatScrollController.position.minScrollExtent;
      _chatScrollController.jumpTo(target);
      if (retries > 0) {
        Future<void>.delayed(
          const Duration(milliseconds: 16),
          () => _jumpChatToBottom(retries: retries - 1),
        );
        return;
      }
      _chatInitialScrollPending = false;
    });
  }

  Future<Uint8List?> _pickSingleImage() async {
    final FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: false,
      withData: true,
    );
    if (result == null || result.files.isEmpty) return null;
    final PlatformFile file = result.files.first;
    Uint8List? bytes = file.bytes;
    if (bytes == null && file.path != null) {
      try {
        bytes = await File(file.path!).readAsBytes();
      } catch (_) {
        bytes = null;
      }
    }
    if (bytes == null || bytes.isEmpty) return null;
    return _sanitizePngIccProfile(bytes);
  }
}
