part of '../../../home_page.dart';

extension _HomeSkillsImportDialog on _HomePageState {
  Future<void> _showSkillImportConfirmDialog(
    HomeThemeStyle theme,
    _SkillImportPreview preview,
    List<int> zipBytes,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        bool importing = false;
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setDialogState) {
            final Size viewport = MediaQuery.sizeOf(context);
            final double dialogWidth =
                (viewport.width - 32).clamp(320.0, 560.0).toDouble();
            final double dialogMaxHeight = viewport.height * 0.86;
            return AlertDialog(
              backgroundColor: theme.popupBg,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: theme.panelEdge),
              ),
              title: Text(
                '\u5bfc\u5165\u9884\u89c8',
                style: TextStyle(color: theme.textMain),
              ),
              content: SizedBox(
                width: dialogWidth,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: dialogMaxHeight),
                  child: SingleChildScrollView(
                    child: _buildSkillPreview(theme, preview),
                  ),
                ),
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: importing
                      ? null
                      : () => Navigator.of(dialogContext).pop(),
                  child: Text(
                    '\u53d6\u6d88',
                    style: TextStyle(color: theme.textSub),
                  ),
                ),
                FilledButton(
                  onPressed: !preview.isValid || importing
                      ? null
                      : () async {
                          setDialogState(() {
                            importing = true;
                          });
                          try {
                            await _installImportedSkillZipBytes(
                              preview: preview,
                              zipBytes: zipBytes,
                            );
                            await _loadSkillsFromStorage();
                            await _syncAssistantSkillDataSnapshot();
                            if (!mounted) {
                              return;
                            }
                            setState(() {
                              _editingSkillOriginalName = '';
                              _skillDraftSource = _SkillSource.imported;
                              _skillTabIndex = 0;
                            });
                            if (!dialogContext.mounted) {
                              return;
                            }
                            if (Navigator.of(dialogContext).canPop()) {
                              Navigator.of(dialogContext).pop();
                            }
                            _showSkillImportMessage(
                              '\u5bfc\u5165\u6210\u529f\uff0c\u5df2\u70ed\u66f4\u65b0',
                            );
                          } catch (error) {
                            setDialogState(() {
                              importing = false;
                            });
                            _showSkillImportMessage(
                              '\u5bfc\u5165\u5931\u8d25: $error',
                            );
                          }
                        },
                  child: importing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('\u786e\u8ba4\u5bfc\u5165'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
