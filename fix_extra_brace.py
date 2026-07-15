import re
import os

file_path = 'lib/features/notes/presentation/pages/spreadsheet_editor_page.dart'
with open(file_path, 'r') as f:
    content = f.read()

content = content.rstrip()
if content.endswith("}"):
    content = content[:-1].rstrip()

with open(file_path, 'w') as f:
    f.write(content + "\n")
