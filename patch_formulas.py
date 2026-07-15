import re

file_path = 'lib/features/notes/presentation/pages/spreadsheet_editor_page.dart'
with open(file_path, 'r') as f:
    content = f.read()

import_code = "import 'dart:math' as math;\n"
if "import 'dart:math'" not in content:
    content = content.replace("import 'package:flutter/material.dart';", "import 'package:flutter/material.dart';\n" + import_code)

old_regex = """          final regex = RegExp(r'(SUM|AVG|MAX|MIN|COUNT)\\(([A-Z]+\\d+:[A-Z]+\\d+)\\)');
          expression = expression.replaceAllMapped(regex, (match) {
            final func = match.group(1);
            final range = match.group(2);
            if (range == null) return '0';
            
            final vals = _getValuesInRange(range);
            if (vals.isEmpty) return '0';
            
            if (func == 'SUM') {
              return vals.fold(0.0, (a, b) => a + b).toString();
            } else if (func == 'AVG') {
              return (vals.fold(0.0, (a, b) => a + b) / vals.length).toString();
            } else if (func == 'MAX') {
              return vals.reduce((a, b) => a > b ? a : b).toString();
            } else if (func == 'MIN') {
              return vals.reduce((a, b) => a < b ? a : b).toString();
            } else if (func == 'COUNT') {
              return vals.length.toString();
            }
            return '0';
          });"""

new_regex = """          final regex = RegExp(r'(SUM|AVG|MAX|MIN|COUNT|MEDIAN|STDEV)\\(([A-Z]+\\d+:[A-Z]+\\d+)\\)');
          expression = expression.replaceAllMapped(regex, (match) {
            final func = match.group(1);
            final range = match.group(2);
            if (range == null) return '0';
            
            final vals = _getValuesInRange(range);
            if (vals.isEmpty) return '0';
            
            if (func == 'SUM') {
              return vals.fold(0.0, (a, b) => a + b).toString();
            } else if (func == 'AVG') {
              return (vals.fold(0.0, (a, b) => a + b) / vals.length).toString();
            } else if (func == 'MAX') {
              return vals.reduce((a, b) => a > b ? a : b).toString();
            } else if (func == 'MIN') {
              return vals.reduce((a, b) => a < b ? a : b).toString();
            } else if (func == 'COUNT') {
              return vals.length.toString();
            } else if (func == 'MEDIAN') {
              vals.sort();
              int mid = vals.length ~/ 2;
              if (vals.length % 2 == 1) return vals[mid].toString();
              return ((vals[mid - 1] + vals[mid]) / 2.0).toString();
            } else if (func == 'STDEV') {
              if (vals.length < 2) return '0';
              double avg = vals.fold(0.0, (a, b) => a + b) / vals.length;
              double sumOfSqDiffs = vals.fold(0.0, (a, b) => a + math.pow(b - avg, 2));
              return math.sqrt(sumOfSqDiffs / (vals.length - 1)).toString();
            }
            return '0';
          });
          
          // Also handle ROUND and ABS for single numbers/references temporarily handled by replacing
          final absRegex = RegExp(r'ABS\\(([^\\)]+)\\)');
          expression = expression.replaceAllMapped(absRegex, (match) {
            double? v = double.tryParse(match.group(1) ?? '');
            if (v != null) return v.abs().toString();
            return match.group(0)!;
          });
          
          final roundRegex = RegExp(r'ROUND\\(([^\\)]+)\\)');
          expression = expression.replaceAllMapped(roundRegex, (match) {
            double? v = double.tryParse(match.group(1) ?? '');
            if (v != null) return v.round().toString();
            return match.group(0)!;
          });"""

content = content.replace(old_regex, new_regex)

with open(file_path, 'w') as f:
    f.write(content)
