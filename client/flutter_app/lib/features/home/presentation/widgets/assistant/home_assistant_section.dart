part of '../../../home_page.dart';

const Set<String> _assistantImageExtensions = <String>{
  'png',
  'jpg',
  'jpeg',
  'gif',
  'bmp',
  'webp',
  'svg',
  'tif',
  'tiff',
};

extension _HomeAssistantSection on _HomePageState {
  Widget _buildAssistantPage(HomeThemeStyle theme) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool narrow = constraints.maxWidth < 1180;
        final double panelWidth = narrow ? 300 : 360;
        return Row(
          children: <Widget>[
            Expanded(child: _buildAssistantChatPanel(theme)),
            if (!_assistantProfilePanelCollapsed) const SizedBox(width: 12),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              width: _assistantProfilePanelCollapsed ? 0 : panelWidth,
              child: _assistantProfilePanelCollapsed
                  ? const SizedBox.shrink()
                  : _buildAssistantProfilePanel(theme),
            ),
          ],
        );
      },
    );
  }

  Widget _buildAssistantChatPanel(HomeThemeStyle theme) {
    if (_assistantInitialScrollPending) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _assistantJumpToBottom(retries: 12);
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
                controller: _assistantScrollController,
                reverse: true,
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                itemCount: _assistantChatMessages.length,
                itemBuilder: (BuildContext context, int index) {
                  final int dataIndex =
                      _assistantChatMessages.length - 1 - index;
                  final _ChatMessage message =
                      _assistantChatMessages[dataIndex];
                  final String messageId = dataIndex < _assistantMessages.length
                      ? _assistantMessages[dataIndex].id
                      : '';
                  final bool fromUser = message.role == 'user';
                  final _ThinkTagExtractResult parsedContent =
                      _extractThinkTagContent(message.content);
                  final String messageText = parsedContent.visibleText;
                  final bool speakingNow = !fromUser &&
                      messageId == _assistantStreamingMessageId &&
                      messageText.trim().isEmpty;
                  final bool animateAssistantOutput = !fromUser &&
                      messageId.trim().isNotEmpty &&
                      !_assistantRenderedMessageIds.contains(messageId);
                  final String thoughtText = parsedContent.thinkText;
                  final String thoughtKey = messageId.trim().isEmpty
                      ? 'assistant_$dataIndex'
                      : messageId;
                  final Widget messageBody = Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: Column(
                      crossAxisAlignment: fromUser
                          ? CrossAxisAlignment.end
                          : CrossAxisAlignment.start,
                      children: <Widget>[
                        _buildAssistantAvatar(
                          theme,
                          message,
                          fromUser,
                          speakingNow: speakingNow,
                        ),
                        const SizedBox(height: 8),
                        if (!fromUser && thoughtText.isNotEmpty) ...<Widget>[
                          _buildAssistantThoughtPreview(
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
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              if (message.imageAttachments.isNotEmpty)
                                _buildAssistantMessageImages(message),
                              if (message.imageAttachments.isNotEmpty &&
                                  messageText.trim().isNotEmpty)
                                const SizedBox(height: 8),
                              if (messageText.trim().isNotEmpty)
                                SelectableText(
                                  messageText,
                                  style: TextStyle(
                                    color: theme.textMain,
                                    height: 1.55,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              if (messageText.trim().isEmpty && speakingNow)
                                _buildAssistantSpeakingIndicator(theme),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          margin: EdgeInsets.only(
                            left: fromUser ? 0 : 40,
                            right: fromUser ? 40 : 0,
                          ),
                          child: SelectableText(
                            _assistantMessageMeta(message),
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
                  );
                  return Align(
                    alignment:
                        fromUser ? Alignment.centerRight : Alignment.centerLeft,
                    child: _buildAssistantOutputAnimated(
                      messageId: messageId,
                      enabled: animateAssistantOutput,
                      child: messageBody,
                    ),
                  );
                },
              ),
            ),
          ),
          _buildAssistantInputBar(theme),
        ],
      ),
    );
  }

  Widget _buildAssistantThoughtPreview({
    required HomeThemeStyle theme,
    required String thoughtKey,
    required String thoughtText,
    required bool fromUser,
  }) {
    final bool expanded =
        _assistantThoughtExpandedMessageIds.contains(thoughtKey);
    return Container(
      margin: EdgeInsets.only(
        left: fromUser ? 0 : 40,
        right: fromUser ? 40 : 0,
      ),
      child: InkWell(
        onTap: () {
          setState(() {
            if (expanded) {
              _assistantThoughtExpandedMessageIds.remove(thoughtKey);
            } else {
              _assistantThoughtExpandedMessageIds.add(thoughtKey);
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

  Widget _buildAssistantOutputAnimated({
    required String messageId,
    required bool enabled,
    required Widget child,
  }) {
    if (!enabled) return child;
    return TweenAnimationBuilder<double>(
      key: ValueKey<String>('assistant_output_$messageId'),
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      onEnd: () {
        if (!mounted || messageId.trim().isEmpty) return;
        if (_assistantRenderedMessageIds.contains(messageId)) return;
        setState(() {
          _assistantRenderedMessageIds.add(messageId);
        });
      },
      child: child,
      builder: (
        BuildContext context,
        double value,
        Widget? builtChild,
      ) {
        final double eased =
            Curves.easeOut.transform(value.clamp(0.0, 1.0).toDouble());
        return Opacity(
          opacity: eased,
          child: Transform.translate(
            offset: Offset((1 - eased) * 10, (1 - eased) * 8),
            child: builtChild,
          ),
        );
      },
    );
  }

  String _assistantMessageMeta(_ChatMessage message) {
    if (message.role == 'user') {
      return '${message.time} | Token ${message.tokenCount}';
    }
    final String channelName = _resolveAssistantChannelName(message.provider);
    final String model =
        message.model.trim().isEmpty ? 'unknown' : message.model.trim();
    return '${message.time} | $channelName-$model | Token ${message.tokenCount}';
  }

  String _resolveAssistantChannelName(String provider) {
    final String value = provider.trim();
    if (value.isEmpty) return 'default';
    for (final _ModelChannel item in _modelChannels) {
      if (item.id == value && item.name.trim().isNotEmpty) {
        return item.name.trim();
      }
    }
    return value;
  }

  Widget _buildAssistantAvatar(
      HomeThemeStyle theme, _ChatMessage message, bool fromUser,
      {required bool speakingNow}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (fromUser)
          Text(
            message.agentName,
            style: TextStyle(
              color: theme.textMain,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        if (fromUser) const SizedBox(width: 8),
        CircleAvatar(
          radius: 16,
          backgroundColor: fromUser
              ? theme.accentColor.withValues(alpha: 0.85)
              : theme.avatarBg,
          backgroundImage: message.avatarImageBytes == null
              ? null
              : MemoryImage(message.avatarImageBytes!),
          child: message.avatarImageBytes != null
              ? null
              : Text(
                  message.avatar,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
        ),
        if (!fromUser) const SizedBox(width: 8),
        if (!fromUser)
          Text(
            message.agentName,
            style: TextStyle(
              color: theme.textMain,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
      ],
    );
  }

  Widget _buildAssistantInputBar(HomeThemeStyle theme) {
    final bool canSend = _assistantInputController.text.trim().isNotEmpty ||
        _assistantPendingAttachments.isNotEmpty;
    final bool canInteract = !_sendingAssistantMessage;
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
                if (_assistantPendingAttachments.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _assistantPendingAttachments
                          .map(
                            (_PendingAttachment attachment) =>
                                _buildAssistantAttachmentChip(
                                    theme, attachment),
                          )
                          .toList(growable: false),
                    ),
                  ),
                ],
                Row(
                  children: <Widget>[
                    IconButton(
                      onPressed: canInteract ? _assistantPickAttachment : null,
                      icon: Icon(Icons.add_rounded,
                          color: theme.textSub, size: 20),
                      tooltip: '涓婁紶闄勪欢',
                    ),
                    Expanded(
                      child: Focus(
                        onKeyEvent: (_, KeyEvent event) =>
                            _handleAssistantInputKeyEvent(event),
                        child: TextField(
                          focusNode: _assistantInputFocusNode,
                          controller: _assistantInputController,
                          minLines: 1,
                          maxLines: 4,
                          textInputAction: TextInputAction.send,
                          onChanged: (_) => setState(() {}),
                          onSubmitted: (_) {
                            if (canInteract) {
                              _sendAssistantMessage();
                            }
                          },
                          style: TextStyle(
                            color: theme.textMain,
                            fontSize: 15,
                            fontWeight: FontWeight.w400,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Talk with assistant and press Enter',
                            hintStyle: TextStyle(
                              color: theme.textSub.withValues(alpha: 0.95),
                              fontSize: 15,
                              fontWeight: FontWeight.w400,
                            ),
                            border: InputBorder.none,
                          ),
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
                          canSend && canInteract ? _sendAssistantMessage : null,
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

  KeyEventResult _handleAssistantInputKeyEvent(KeyEvent event) {
    final bool pressedPaste = event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.keyV &&
        (HardwareKeyboard.instance.isControlPressed ||
            HardwareKeyboard.instance.isMetaPressed);
    if (pressedPaste) {
      _assistantTryPasteImageFromClipboard();
    }
    return KeyEventResult.ignored;
  }

  Widget _buildAssistantSpeakingIndicator(
    HomeThemeStyle theme, {
    bool compact = false,
  }) {
    final double dotSize = compact ? 4 : 6;
    final double gap = compact ? 4 : 6;
    final int active = _assistantSpeakingFrame % 3;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List<Widget>.generate(3, (int index) {
        final bool highlighted = index == active;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          margin: EdgeInsets.only(right: index == 2 ? 0 : gap),
          width: dotSize,
          height: dotSize,
          decoration: BoxDecoration(
            color: highlighted
                ? theme.accentColor
                : theme.textSub.withValues(alpha: 0.35),
            shape: BoxShape.circle,
          ),
        );
      }),
    );
  }

  Future<void> _assistantTryPasteImageFromClipboard() async {
    try {
      final _PendingAttachment? clipboardImage =
          await _readClipboardImageAttachment();
      if (clipboardImage != null && mounted) {
        setState(() {
          _assistantPendingAttachments.add(clipboardImage);
        });
        return;
      }

      final String plainText = await _safeReadClipboardText('text/plain');
      final Set<String> candidateSet = <String>{
        ..._extractClipboardPaths(plainText),
      };

      final List<_PendingAttachment> next = <_PendingAttachment>[];
      for (final String path in candidateSet) {
        String normalized = path.trim();
        if (normalized.isEmpty) continue;

        if (normalized.startsWith('file://')) {
          try {
            normalized = Uri.parse(normalized).toFilePath();
          } catch (_) {
            continue;
          }
        }

        final File file = File(normalized);
        if (!await file.exists()) continue;

        final String extension = normalized.contains('.')
            ? normalized.split('.').last.toLowerCase()
            : '';
        if (!_assistantImageExtensions.contains(extension)) continue;

        try {
          final Uint8List bytes =
              _sanitizePngIccProfile(await file.readAsBytes());
          next.add(
            _PendingAttachment(
              name: normalized.split(Platform.pathSeparator).last,
              bytes: bytes,
              extension: extension,
              isImage: true,
            ),
          );
        } catch (_) {
          continue;
        }
      }

      if (next.isEmpty || !mounted) {
        return;
      }

      setState(() {
        _assistantPendingAttachments.addAll(next);
      });
    } catch (_) {
      return;
    }
  }

  Future<_PendingAttachment?> _readClipboardImageAttachment() async {
    try {
      final Uint8List? bytes = await Pasteboard.image;
      if (bytes == null || bytes.isEmpty) {
        final List<String> filePaths = await Pasteboard.files();
        for (final String rawPath in filePaths) {
          String path = rawPath.trim();
          if (path.isEmpty) continue;
          if (path.startsWith('file://')) {
            try {
              path = Uri.parse(path).toFilePath();
            } catch (_) {
              continue;
            }
          }

          final String extension =
              path.contains('.') ? path.split('.').last.toLowerCase() : '';
          if (!_assistantImageExtensions.contains(extension)) continue;

          final File file = File(path);
          if (!await file.exists()) continue;
          final Uint8List fileBytes =
              _sanitizePngIccProfile(await file.readAsBytes());
          if (fileBytes.isEmpty) continue;

          return _PendingAttachment(
            name: path.split(Platform.pathSeparator).last,
            bytes: fileBytes,
            extension: extension,
            isImage: true,
          );
        }
        return null;
      }
      return _PendingAttachment(
        name: 'clipboard-${DateTime.now().millisecondsSinceEpoch}.png',
        bytes: _sanitizePngIccProfile(bytes),
        extension: 'png',
        isImage: true,
      );
    } catch (_) {
      return null;
    }
  }

  Future<String> _safeReadClipboardText(String format) async {
    try {
      final ClipboardData? data = await Clipboard.getData(format);
      return data?.text?.trim() ?? '';
    } catch (_) {
      return '';
    }
  }

  List<String> _extractClipboardPaths(String text) {
    final List<String> paths = <String>[];
    final List<String> lines = text
        .split(RegExp(r'\r?\n'))
        .map((String item) => item.trim())
        .where((String item) => item.isNotEmpty)
        .toList(growable: false);

    for (final String line in lines) {
      String candidate = line;
      if (candidate.startsWith('"') && candidate.endsWith('"')) {
        candidate = candidate.substring(1, candidate.length - 1);
      }
      if (candidate.contains('://') && !candidate.startsWith('file://')) {
        continue;
      }
      paths.add(candidate);
    }

    return paths;
  }

  Widget _buildAssistantMessageImages(_ChatMessage message) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: message.imageAttachments
          .map(
            (_MessageImageAttachment item) => GestureDetector(
              onDoubleTap: () => _showAssistantImagePreview(item),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.memory(
                  item.bytes,
                  width: 180,
                  height: 120,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          )
          .toList(growable: false),
    );
  }

  Future<void> _showAssistantImagePreview(
      _MessageImageAttachment attachment) async {
    await showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.82),
      builder: (BuildContext dialogContext) {
        return GestureDetector(
          onTap: () => Navigator.of(dialogContext).pop(),
          child: Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: const EdgeInsets.all(24),
            child: Stack(
              children: <Widget>[
                Positioned.fill(
                  child: InteractiveViewer(
                    minScale: 0.8,
                    maxScale: 5,
                    child: Center(
                      child:
                          Image.memory(attachment.bytes, fit: BoxFit.contain),
                    ),
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.45),
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      icon:
                          const Icon(Icons.close_rounded, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildAssistantAttachmentChip(
    HomeThemeStyle theme,
    _PendingAttachment attachment,
  ) {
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
              child: Icon(
                attachment.isImage
                    ? Icons.image_outlined
                    : Icons.insert_drive_file_outlined,
                size: 28,
                color: theme.textSub,
              ),
            ),
          const SizedBox(height: 6),
          Row(
            children: <Widget>[
              Icon(
                attachment.isImage
                    ? Icons.image_outlined
                    : Icons.insert_drive_file_outlined,
                size: 14,
                color: theme.textSub,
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
                    _assistantPendingAttachments.remove(attachment);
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

  Future<void> _assistantPickAttachment() async {
    final FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      allowMultiple: true,
      withData: true,
    );
    if (result == null || result.files.isEmpty || !mounted) return;

    final List<_PendingAttachment> attachments = <_PendingAttachment>[];
    for (final PlatformFile file in result.files) {
      Uint8List? bytes = file.bytes;
      if (bytes == null && file.path != null) {
        try {
          bytes = await File(file.path!).readAsBytes();
        } catch (_) {
          bytes = null;
        }
      }

      final String extension = (file.extension ??
              (file.path != null && file.path!.contains('.')
                  ? file.path!.split('.').last
                  : ''))
          .toLowerCase();
      final bool isImage = _assistantImageExtensions.contains(extension);
      if (isImage && bytes != null && bytes.isNotEmpty) {
        bytes = _sanitizePngIccProfile(bytes);
      }

      attachments.add(
        _PendingAttachment(
          name: file.name,
          bytes: bytes,
          extension: extension,
          isImage: isImage,
        ),
      );
    }

    setState(() {
      _assistantPendingAttachments.addAll(attachments);
    });
  }

  Future<Uint8List?> _assistantPickSingleImage() async {
    final FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: false,
      withData: true,
    );
    if (result == null || result.files.isEmpty) return null;

    final PlatformFile file = result.files.first;
    if (file.bytes != null) {
      return _sanitizePngIccProfile(file.bytes!);
    }
    if (file.path != null) {
      try {
        return _sanitizePngIccProfile(await File(file.path!).readAsBytes());
      } catch (_) {
        return null;
      }
    }
    return null;
  }
}
