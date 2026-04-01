part of '../../../home_page.dart';

extension _HomeAgentSkillPicker on _HomePageState {
  static const String _skillBindingHeader = '[Bound Skills]';
  static const String _skillBindingFooter = '[End Bound Skills]';

  Future<List<String>> _showAgentSkillPickerDialog({
    required HomeThemeStyle theme,
    required List<String> current,
  }) async {
    final List<String> options = _skillItems
        .map((_SkillItem item) => item.name.trim())
        .where((String item) => item.isNotEmpty)
        .toSet()
        .toList(growable: false)
      ..sort();

    if (options.isEmpty) {
      _showSkillImportMessage(
          '\u6682\u65e0\u53ef\u9009\u6280\u80fd\uff0c\u8bf7\u5148\u5728\u6280\u80fd\u9875\u5bfc\u5165\u6216\u521b\u5efa');
      return List<String>.from(current);
    }

    final List<String>? selected = await showDialog<List<String>>(
      context: context,
      builder: (BuildContext dialogContext) {
        final Set<String> picked = current
            .map((String item) => item.trim())
            .where((String item) => item.isNotEmpty)
            .toSet();

        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setDialogState) {
            return AlertDialog(
              backgroundColor: theme.popupBg,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: theme.panelEdge),
              ),
              title: Text('\u9009\u62e9\u6280\u80fd',
                  style: TextStyle(color: theme.textMain)),
              content: SizedBox(
                width: 420,
                child: ListView(
                  shrinkWrap: true,
                  children: options
                      .map(
                        (String skill) => CheckboxListTile(
                          value: picked.contains(skill),
                          onChanged: (bool? value) {
                            setDialogState(() {
                              if (value == true) {
                                picked.add(skill);
                              } else {
                                picked.remove(skill);
                              }
                            });
                          },
                          title: Text(
                            skill,
                            style: TextStyle(color: theme.textMain),
                          ),
                          contentPadding: EdgeInsets.zero,
                          controlAffinity: ListTileControlAffinity.leading,
                          activeColor: theme.accentColor,
                        ),
                      )
                      .toList(growable: false),
                ),
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text('\u53d6\u6d88',
                      style: TextStyle(color: theme.textSub)),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(dialogContext)
                      .pop(picked.toList(growable: false)..sort()),
                  child: const Text('\u786e\u5b9a'),
                ),
              ],
            );
          },
        );
      },
    );

    if (selected == null) {
      return List<String>.from(current);
    }
    return selected;
  }

  String _composeAgentPromptWithSkills({
    required String basePrompt,
    required List<String> skillNames,
  }) {
    final String cleanPrompt = _stripBoundSkillsFromPrompt(basePrompt).trim();
    final List<String> cleanSkills = skillNames
        .map((String item) => item.trim())
        .where((String item) => item.isNotEmpty)
        .toSet()
        .toList(growable: false)
      ..sort();

    if (cleanSkills.isEmpty) {
      return cleanPrompt;
    }

    final String skillsBlock = <String>[
      _skillBindingHeader,
      ...cleanSkills.map((String item) => '- $item'),
      _skillBindingFooter,
    ].join('\n');

    if (cleanPrompt.isEmpty) {
      return skillsBlock;
    }
    return '$cleanPrompt\n\n$skillsBlock';
  }

  String _stripBoundSkillsFromPrompt(String prompt) {
    final String text = prompt.trimRight();
    final int start = text.indexOf(_skillBindingHeader);
    if (start < 0) {
      return text;
    }
    final int end = text.indexOf(_skillBindingFooter, start);
    if (end < 0) {
      return text.substring(0, start).trimRight();
    }
    final int removeEnd = end + _skillBindingFooter.length;
    final String before = text.substring(0, start).trimRight();
    final String after = text.substring(removeEnd).trimLeft();
    if (before.isEmpty) return after;
    if (after.isEmpty) return before;
    return '$before\n$after';
  }
}
