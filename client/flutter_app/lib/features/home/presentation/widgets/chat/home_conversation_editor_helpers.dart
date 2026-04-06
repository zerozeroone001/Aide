part of '../../../home_page.dart';

extension _HomeConversationEditorHelpers on _HomePageState {
  InputDecoration _dialogInputDecoration(HomeThemeStyle theme,
      {required String label}) {
    return InputDecoration(
      labelText: label,
      floatingLabelBehavior: FloatingLabelBehavior.always,
      labelStyle: TextStyle(color: theme.textSub),
      filled: true,
      fillColor: theme.popupBg,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: theme.panelEdge)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: theme.accentColor)),
    );
  }

  String _normalizeProvider(String raw) {
    if (_modelChannels.isEmpty) return '';
    final String value = raw.trim();
    if (value.isEmpty) return _modelChannels.first.id;

    final _ModelChannel? byId = _modelChannels
        .cast<_ModelChannel?>()
        .firstWhere((_ModelChannel? e) => e?.id == value, orElse: () => null);
    if (byId != null) return byId.id;

    final String lower = value.toLowerCase();
    final _ModelChannel? byName =
        _modelChannels.cast<_ModelChannel?>().firstWhere(
              (_ModelChannel? e) =>
                  e != null &&
                  (e.name.toLowerCase() == lower ||
                      e.type.label.toLowerCase() == lower),
              orElse: () => null,
            );
    if (byName != null) return byName.id;

    final _ModelChannel? fuzzy =
        _modelChannels.cast<_ModelChannel?>().firstWhere(
      (_ModelChannel? e) {
        if (e == null) return false;
        final String n = e.name.toLowerCase();
        final String t = e.type.label.toLowerCase();
        return n.contains(lower) || t.contains(lower);
      },
      orElse: () => null,
    );
    return fuzzy?.id ?? _modelChannels.first.id;
  }
}

class _ModelPickerSelection {
  const _ModelPickerSelection({
    required this.model,
    this.channelId = '',
  });

  final String channelId;
  final String model;
}

class _ModelPickerOption {
  const _ModelPickerOption({
    required this.model,
    required this.bestChannelId,
    required this.bestChannelName,
    required this.status,
    required this.latencyMs,
    required this.channelIds,
  });

  final String model;
  final String bestChannelId;
  final String bestChannelName;
  final _ModelMonitorStatus status;
  final int? latencyMs;
  final List<String> channelIds;
}

class _ModelPickerChannelCandidate {
  const _ModelPickerChannelCandidate({
    required this.channelId,
    required this.channelName,
    required this.status,
    required this.latencyMs,
  });

  final String channelId;
  final String channelName;
  final _ModelMonitorStatus status;
  final int? latencyMs;
}
