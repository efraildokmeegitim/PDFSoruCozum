import re

file_path = 'lib/features/notes/presentation/pages/spreadsheet_editor_page.dart'
with open(file_path, 'r') as f:
    content = f.read()

import_old = """import 'package:flutter/material.dart';"""
import_new = """import 'package:flutter/material.dart';\nimport 'package:flutter/services.dart';"""
if "package:flutter/services.dart" not in content:
    content = content.replace(import_old, import_new)

help_button_old = """        actions: [
          IconButton(
            icon: const Icon(Icons.table_chart),"""
help_button_new = """        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline),
            tooltip: 'Formül Yardımı',
            onPressed: () => _showFormulaHelp(context),
          ),
          IconButton(
            icon: const Icon(Icons.table_chart),"""
content = content.replace(help_button_old, help_button_new)

helper_method = """
  void _showFormulaHelp(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.6,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          expand: false,
          builder: (context, scrollController) {
            final formulas = [
              {'name': 'TOPLA(A1:A5)', 'desc': 'Belirtilen aralıktaki tüm sayıları toplar.'},
              {'name': 'ORTALAMA(A1:B5)', 'desc': 'Belirtilen aralıktaki sayıların ortalamasını alır.'},
              {'name': 'DÜŞEYARA("Elma", A1:C10, 2)', 'desc': 'İlk sütunda "Elma"yı arar, bulduğunda aynı satırın 2. sütunundaki değeri getirir.'},
              {'name': 'EĞER(A1>10, "Büyük", "Küçük")', 'desc': 'Mantıksal bir sınama yapar (A1 10\\'dan büyük mü?).'},
              {'name': 'BAĞ_DEĞ_SAY(A1:A5)', 'desc': 'Aralıktaki sadece sayı içeren hücreleri sayar.'},
              {'name': 'BAĞ_DEĞ_DOLU_SAY(A1:A5)', 'desc': 'Aralıktaki boş olmayan tüm hücreleri sayar.'},
              {'name': 'MAK(A1:A5)', 'desc': 'Aralıktaki en büyük sayıyı bulur.'},
              {'name': 'MİN(A1:A5)', 'desc': 'Aralıktaki en küçük sayıyı bulur.'},
              {'name': 'BÜYÜK(A1:A5, 2)', 'desc': 'Aralıktaki en büyük 2. sayıyı bulur.'},
              {'name': 'KÜÇÜK(A1:A5, 1)', 'desc': 'Aralıktaki en küçük 1. sayıyı bulur.'},
              {'name': 'BUGÜN()', 'desc': 'Günün tarihini getirir.'},
              {'name': 'ŞİMDİ()', 'desc': 'Şu anki tarih ve saati getirir.'},
              {'name': 'BİRLEŞTİR(A1, B1)', 'desc': 'Birden fazla metni veya hücreyi birleştirir.'},
              {'name': 'YAZIM.DÜZENİ(A1)', 'desc': 'Metnin ilk harflerini büyük yapar.'},
              {'name': 'MUTLAK(A1)', 'desc': 'Sayının mutlak değerini (pozitif halini) verir.'},
              {'name': 'YUVARLA(A1)', 'desc': 'Sayıyı en yakın tam sayıya yuvarlar.'},
              {'name': 'RASTGELEARADA(1, 100)', 'desc': '1 ile 100 arasında rastgele bir sayı üretir.'},
            ];

            return Column(
              children: [
                const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Text(
                    'Formül Rehberi',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    controller: scrollController,
                    itemCount: formulas.length,
                    separatorBuilder: (context, index) => const Divider(),
                    itemBuilder: (context, index) {
                      final f = formulas[index];
                      return ListTile(
                        title: Text('=' + f['name']!, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
                        subtitle: Text(f['desc']!),
                        trailing: IconButton(
                          icon: const Icon(Icons.copy, size: 20),
                          tooltip: 'Kopyala',
                          onPressed: () {
                             Clipboard.setData(ClipboardData(text: '=' + f['name']!));
                             ScaffoldMessenger.of(context).showSnackBar(
                               SnackBar(content: Text('Formül kopyalandı: =' + f['name']!)),
                             );
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
"""

# Insert _showFormulaHelp at the end of _SpreadsheetEditorPageState class
# Find the last closing brace of the class
last_brace_index = content.rfind('}')
if last_brace_index != -1:
    content = content[:last_brace_index] + helper_method + content[last_brace_index:]

with open(file_path, 'w') as f:
    f.write(content)
