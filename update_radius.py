import os
import re

files_to_update = [
    'lib/features/home/presentation/pages/main_layout_page.dart',
    'lib/features/notes/presentation/pages/note_editor_page.dart',
    'lib/features/canvas/presentation/pages/canvas_editor_page.dart',
    'lib/features/notes/presentation/pages/spreadsheet_editor_page.dart',
    'lib/features/pdf_reader/presentation/pages/pdf_reader_page.dart',
]

def replace_radius(content):
    content = re.sub(r'BorderRadius\.circular\([48]\)', r'BorderRadius.circular(16)', content)
    content = re.sub(r'BorderRadius\.circular\(12\)', r'BorderRadius.circular(24)', content)
    content = re.sub(r'BorderRadius\.circular\(16\)', r'BorderRadius.circular(24)', content)
    content = re.sub(r'Radius\.circular\(12\)', r'Radius.circular(24)', content)
    content = re.sub(r'Radius\.circular\(20\)', r'Radius.circular(28)', content)
    return content

for path in files_to_update:
    if os.path.exists(path):
        with open(path, 'r') as f:
            content = f.read()
        new_content = replace_radius(content)
        with open(path, 'w') as f:
            f.write(new_content)

