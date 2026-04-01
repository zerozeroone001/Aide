part of '../../../home_page.dart';

extension _HomeThemeSwitchDialog on _HomePageState {
  Future<void> _showThemePickerDialog() async {
    final HomeThemeStyle? selectedTheme = await showDialog<HomeThemeStyle>(
      context: context,
      builder: (BuildContext dialogContext) {
        return Dialog(
          backgroundColor: _currentTheme.popupBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: _currentTheme.panelEdge),
          ),
          child: SizedBox(
            width: 880,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    '选择主题',
                    style: TextStyle(
                      color: _currentTheme.textMain,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 420,
                    child: GridView.count(
                      crossAxisCount: 3,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 1.5,
                      children: homeThemeStyles
                          .map(
                            (HomeThemeStyle item) => _buildThemeSelectCard(
                              theme: item,
                              selected: item.key == _currentTheme.key,
                              onTap: () => Navigator.of(dialogContext).pop(item),
                            ),
                          )
                          .toList(growable: false),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (!mounted || selectedTheme == null) return;
    setState(() {
      _currentTheme = selectedTheme;
    });
  }

  Widget _buildThemeSelectCard({
    required HomeThemeStyle theme,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: theme.frameColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? theme.accentColor : theme.panelEdge,
            width: selected ? 2 : 1,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: theme.panelColor,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: theme.panelEdge),
                  ),
                  child: Row(
                    children: <Widget>[
                      Expanded(child: Container(color: theme.frameColor)),
                      Expanded(child: Container(color: theme.accentColor)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                theme.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: theme.textMain,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

