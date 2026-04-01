part of '../../../home_page.dart';

extension _HomeChatSkillPrompt on _HomePageState {
  String _buildAgentBoundSkillsSnapshot(List<String> skillNames) {
    final List<String> selected = skillNames
        .map((String item) => item.trim())
        .where((String item) => item.isNotEmpty)
        .toSet()
        .toList(growable: false)
      ..sort();
    if (selected.isEmpty) {
      return '';
    }

    final Map<String, _SkillItem> byName = <String, _SkillItem>{
      for (final _SkillItem item in _skillItems) item.name.trim(): item,
    };

    return selected.map((String name) {
      final _SkillItem? item = byName[name];
      if (item == null) {
        return '- $name | status=missing';
      }
      final String path =
          item.installedPath.trim().isEmpty ? '-' : item.installedPath.trim();
      final String updated = item.updatedAt.toIso8601String();
      return '- ${item.name} | source=${item.source.name} | updated=$updated | path=$path | ${item.description}';
    }).join('\n');
  }
}
