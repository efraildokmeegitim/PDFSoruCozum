import re

with open('lib/core/theme/app_theme.dart', 'r') as f:
    content = f.read()

common_theme_parts = """
      cardTheme: CardTheme(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        clipBehavior: Clip.antiAlias,
      ),
      dialogTheme: DialogTheme(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Colors.grey, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Colors.blue, width: 2),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),"""

# Insert common_theme_parts into each theme just before elevatedButtonTheme
content = re.sub(r'(\s+)(elevatedButtonTheme:)', r'\1' + common_theme_parts.strip() + r'\n\1\2', content)

# Change elevatedButtonTheme circular(16) to circular(24) maybe? Or 20.
content = re.sub(r'BorderRadius.circular\(16\)', r'BorderRadius.circular(20)', content)

# Keep floating action button circular(20) or change to 24? Leave it 20.

with open('lib/core/theme/app_theme.dart', 'w') as f:
    f.write(content)
