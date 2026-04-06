part of '../../../home_page.dart';

const Set<String> _messageImageExtensions = <String>{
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

class _MessageBodySegment {
  const _MessageBodySegment.text(this.text)
      : imageUrl = '',
        alt = '',
        isImage = false;

  const _MessageBodySegment.image({
    required this.imageUrl,
    required this.alt,
  })  : text = '',
        isImage = true;

  final bool isImage;
  final String text;
  final String imageUrl;
  final String alt;
}

extension _HomeMessageContentRenderer on _HomePageState {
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

  Widget _buildMessageBodyContent({
    required HomeThemeStyle theme,
    required String messageText,
    List<_MessageImageAttachment> imageAttachments =
        const <_MessageImageAttachment>[],
  }) {
    final List<Widget> children = <Widget>[];
    if (imageAttachments.isNotEmpty) {
      children.add(_buildMemoryMessageImages(imageAttachments));
    }

    final List<_MessageBodySegment> segments = _parseMessageBody(messageText);
    for (final _MessageBodySegment segment in segments) {
      if (segment.isImage) {
        children.add(
          _buildNetworkMessageImage(
            theme: theme,
            imageUrl: segment.imageUrl,
            altText: segment.alt,
          ),
        );
        continue;
      }
      if (segment.text.trim().isEmpty) continue;
      children.add(
        SelectableText(
          segment.text,
          style: TextStyle(
            color: theme.textMain,
            height: 1.55,
            fontSize: 15,
            fontWeight: FontWeight.w400,
          ),
        ),
      );
    }

    if (children.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: _interleaveMessageSpacing(children, gap: 8),
    );
  }

  List<Widget> _interleaveMessageSpacing(
    List<Widget> children, {
    double gap = 8,
  }) {
    if (children.length <= 1) return children;
    final List<Widget> output = <Widget>[];
    for (int i = 0; i < children.length; i++) {
      if (i > 0) output.add(SizedBox(height: gap));
      output.add(children[i]);
    }
    return output;
  }

  List<_MessageBodySegment> _parseMessageBody(String rawText) {
    final String text = rawText.replaceAll('\r\n', '\n');
    if (text.trim().isEmpty) return const <_MessageBodySegment>[];

    final List<_MessageBodySegment> segments = <_MessageBodySegment>[];
    int cursor = 0;
    while (cursor < text.length) {
      final int imageStart = text.indexOf('![', cursor);
      if (imageStart < 0) {
        segments
            .addAll(_parseTextWithStandaloneImageUrls(text.substring(cursor)));
        break;
      }

      if (imageStart > cursor) {
        segments.addAll(
          _parseTextWithStandaloneImageUrls(text.substring(cursor, imageStart)),
        );
      }

      final int altClose = text.indexOf(']', imageStart + 2);
      if (altClose < 0 ||
          altClose + 1 >= text.length ||
          text[altClose + 1] != '(') {
        segments.add(const _MessageBodySegment.text('!['));
        cursor = imageStart + 2;
        continue;
      }

      final int urlClose = _findMarkdownUrlCloseParen(text, altClose + 1);
      if (urlClose < 0) {
        segments.addAll(
          _parseTextWithStandaloneImageUrls(text.substring(imageStart)),
        );
        break;
      }

      final String alt = text.substring(imageStart + 2, altClose).trim();
      final String url = text.substring(altClose + 2, urlClose).trim();
      if (_isHttpUrl(url)) {
        segments.add(_MessageBodySegment.image(imageUrl: url, alt: alt));
      } else {
        segments.addAll(
          _parseTextWithStandaloneImageUrls(
            text.substring(imageStart, urlClose + 1),
          ),
        );
      }
      cursor = urlClose + 1;
    }

    return _mergeAdjacentTextSegments(segments);
  }

  List<_MessageBodySegment> _parseTextWithStandaloneImageUrls(String text) {
    if (text.isEmpty) return const <_MessageBodySegment>[];
    final List<_MessageBodySegment> segments = <_MessageBodySegment>[];
    final List<String> lines = text.split('\n');
    final StringBuffer buffer = StringBuffer();

    void flushBuffer() {
      if (buffer.isEmpty) return;
      segments.add(_MessageBodySegment.text(buffer.toString()));
      buffer.clear();
    }

    for (final String line in lines) {
      final String trimmed = line.trim();
      if (_isStandaloneImageUrl(trimmed)) {
        flushBuffer();
        segments.add(
          _MessageBodySegment.image(
            imageUrl: trimmed,
            alt: 'Generated Image',
          ),
        );
        continue;
      }
      if (buffer.isNotEmpty) buffer.write('\n');
      buffer.write(line);
    }

    flushBuffer();
    return segments;
  }

  List<_MessageBodySegment> _mergeAdjacentTextSegments(
    List<_MessageBodySegment> source,
  ) {
    if (source.length <= 1) return source;
    final List<_MessageBodySegment> merged = <_MessageBodySegment>[];
    final StringBuffer textBuffer = StringBuffer();

    void flushText() {
      if (textBuffer.isEmpty) return;
      merged.add(_MessageBodySegment.text(textBuffer.toString()));
      textBuffer.clear();
    }

    for (final _MessageBodySegment segment in source) {
      if (!segment.isImage) {
        textBuffer.write(segment.text);
        continue;
      }
      flushText();
      merged.add(segment);
    }
    flushText();
    return merged;
  }

  int _findMarkdownUrlCloseParen(String text, int openParenIndex) {
    int depth = 0;
    for (int i = openParenIndex; i < text.length; i++) {
      final String char = text[i];
      if (char == '(') {
        depth++;
        continue;
      }
      if (char != ')') continue;
      depth--;
      if (depth == 0) return i;
    }
    return -1;
  }

  bool _isHttpUrl(String value) {
    if (value.isEmpty) return false;
    final Uri? uri = Uri.tryParse(value);
    if (uri == null) return false;
    return uri.scheme == 'http' || uri.scheme == 'https';
  }

  bool _isStandaloneImageUrl(String value) {
    if (!_isHttpUrl(value)) return false;
    final Uri? uri = Uri.tryParse(value);
    final String path = uri?.path.toLowerCase() ?? '';
    if (path.isEmpty || !path.contains('.')) return false;
    final String extension = path.split('.').last;
    return _messageImageExtensions.contains(extension);
  }

  Widget _buildMemoryMessageImages(List<_MessageImageAttachment> attachments) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: attachments
          .map(
            (_MessageImageAttachment item) => GestureDetector(
              onTap: () => _showAssistantImagePreview(item),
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

  Widget _buildNetworkMessageImage({
    required HomeThemeStyle theme,
    required String imageUrl,
    required String altText,
  }) {
    final String semanticLabel =
        altText.trim().isEmpty ? 'Generated Image' : altText;
    return GestureDetector(
      onTap: () => _showNetworkImagePreview(imageUrl),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Container(
          constraints: const BoxConstraints(
            maxWidth: 320,
            maxHeight: 320,
            minWidth: 140,
            minHeight: 100,
          ),
          decoration: BoxDecoration(
            color: theme.popupBg,
            border: Border.all(color: theme.panelEdge),
          ),
          child: Image.network(
            imageUrl,
            fit: BoxFit.contain,
            semanticLabel: semanticLabel,
            errorBuilder:
                (BuildContext context, Object error, StackTrace? stackTrace) {
              return Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    Icon(
                      Icons.broken_image_outlined,
                      color: theme.textSub,
                      size: 28,
                    ),
                    const SizedBox(height: 6),
                    SelectableText(
                      imageUrl,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: theme.textSub,
                        fontSize: 11,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _showAssistantImagePreview(
    _MessageImageAttachment attachment,
  ) async {
    await _showImagePreviewDialog(
      image: Image.memory(
        attachment.bytes,
        fit: BoxFit.contain,
      ),
    );
  }

  Future<void> _showNetworkImagePreview(String imageUrl) async {
    await _showImagePreviewDialog(
      image: Image.network(
        imageUrl,
        fit: BoxFit.contain,
      ),
    );
  }

  Future<void> _showImagePreviewDialog({required Widget image}) async {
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
                    child: Center(child: image),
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
}
