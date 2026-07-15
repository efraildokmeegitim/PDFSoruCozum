import re
import os

file_path = 'lib/features/notes/presentation/pages/spreadsheet_editor_page.dart'
with open(file_path, 'r') as f:
    content = f.read()

# I need to fix the placement of missing_methods
# Right now we have:
#       },
#     );
#
#   bool _showFilters = false;
#
# I need to insert `  }\n` before `bool _showFilters = false;`

if "    );\n\n  bool _showFilters = false;" in content:
    content = content.replace("    );\n\n  bool _showFilters = false;", "    );\n  }\n\n  bool _showFilters = false;")
elif "    );\n  \n  bool _showFilters = false;" in content:
    content = content.replace("    );\n  \n  bool _showFilters = false;", "    );\n  }\n\n  bool _showFilters = false;")
elif "    );\n\n  bool _showFilters = false;" not in content:
    content = content.replace("    );\n\n  bool _showFilters", "    );\n  }\n\n  bool _showFilters")
    content = content.replace("    );\n  bool _showFilters", "    );\n  }\n\n  bool _showFilters")

with open(file_path, 'w') as f:
    f.write(content)

