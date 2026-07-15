import re
import os

file_path = 'lib/features/notes/presentation/pages/spreadsheet_editor_page.dart'
with open(file_path, 'r') as f:
    content = f.read()

content = content.replace("Expression exp = parser.parse(expression);", "math.Expression exp = parser.parse(expression);")
content = content.replace("ContextModel cm = ContextModel();", "math.ContextModel cm = math.ContextModel();")
content = content.replace("EvaluationType.REAL", "math.EvaluationType.REAL")

with open(file_path, 'w') as f:
    f.write(content)
