import re

with open('lib/features/notes/presentation/pages/spreadsheet_editor_page.dart', 'r') as f:
    content = f.read()

import_statement = "import '../widgets/cover_photo_header.dart';\n"
if "import '../widgets/cover_photo_header.dart';" not in content:
    content = content.replace("import 'package:flutter/material.dart';", "import 'package:flutter/material.dart';\n" + import_statement)

content = content.replace("    return Scaffold(\n      body: Column(\n        children: [", "    return Scaffold(\n      body: Column(\n        children: [\n          CoverPhotoHeader(item: widget.note),")

with open('lib/features/notes/presentation/pages/spreadsheet_editor_page.dart', 'w') as f:
    f.write(content)
