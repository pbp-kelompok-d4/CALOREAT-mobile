import 'package:caloreat_mobile/main.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class ThemeModeButton extends StatelessWidget {
  const ThemeModeButton({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<AppThemeController>();
    final isDarkMode = theme.isDarkMode;
    const darkFill = Color(0xFF211F1A);
    const lightFill = Color(0xFFE0DBCF);
    return Tooltip(
      message: isDarkMode ? 'Switch to light mode' : 'Switch to dark mode',
      child: SizedBox.square(
        dimension: 40,
        child: Material(
          color: isDarkMode ? lightFill : darkFill,
          shape: const CircleBorder(
            side: BorderSide(color: AppColors.primary, width: 2.5),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () {
              HapticFeedback.selectionClick();
              theme.setDarkMode(!isDarkMode);
            },
            child: Center(
              child: Icon(
                isDarkMode ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                size: 20,
                color: isDarkMode ? darkFill : lightFill,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
