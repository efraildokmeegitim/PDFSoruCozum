import re

with open('lib/core/theme/app_theme.dart', 'r') as f:
    content = f.read()

content = content.replace('CardTheme(', 'CardThemeData(')
content = content.replace('DialogTheme(', 'DialogThemeData(')

with open('lib/core/theme/app_theme.dart', 'w') as f:
    f.write(content)
