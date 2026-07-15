import re

file_path = 'lib/features/notes/presentation/pages/spreadsheet_editor_page.dart'
with open(file_path, 'r') as f:
    content = f.read()

# Insert the translation map at the beginning of _evaluateFormula
eval_old = """  void _evaluateFormula(PlutoGridStateManager? stateManager, PlutoCell cell, String expression) {
    if (stateManager == null) return;
    try {
      expression = expression.trim().toUpperCase();"""

eval_new = """  void _evaluateFormula(PlutoGridStateManager? stateManager, PlutoCell cell, String expression) {
    if (stateManager == null) return;
    try {
      expression = expression.trim().toUpperCase();

      Map<String, String> translations = {
        'TOPLA': 'SUM',
        'ORTALAMA': 'AVG',
        'MAK': 'MAX',
        'MİN': 'MIN', 'MIN': 'MIN',
        'BAĞ_DEĞ_SAY': 'COUNT',
        'SAY': 'COUNT',
        'BAĞ_DEĞ_DOLU_SAY': 'COUNTA',
        'DOLUSAY': 'COUNTA',
        'ORTANCA': 'MEDIAN',
        'STSAPMA': 'STDEV',
        'ÇARPIM': 'PRODUCT',
        'MUTLAK': 'ABS',
        'YUVARLA': 'ROUND',
        'Pİ': 'PI', 'PI': 'PI',
        'S_SAYI_ÜRET': 'RAND',
        'RASTGELEARADA': 'RANDBETWEEN',
        'KAREKÖK': 'SQRT',
        'ÇARPINIM': 'FACT',
        'ÜS': 'EXP',
        'KUVVET': 'POWER',
        'İŞARET': 'SIGN',
        'NSAT': 'TRUNC',
        'KOMBİNASYON': 'COMBIN', 'KOMBINASYON': 'COMBIN',
        'BÜYÜKHARF': 'UPPER',
        'KÜÇÜKHARF': 'LOWER',
        'UZUNLUK': 'LEN',
        'BİRLEŞTİR': 'CONCAT', 'BIRLEŞTIR': 'CONCAT',
        'KIRP': 'TRIM',
        'YAZIM.DÜZENİ': 'PROPER', 'YAZIM.DÜZENI': 'PROPER',
        'SOLDAN': 'LEFT',
        'SAĞDAN': 'RIGHT',
        'YERİNEKOY': 'SUBSTITUTE',
        'ÖZDEŞ': 'EXACT',
        'BUL': 'FIND',
        'YİNELE': 'REPT', 'YINELE': 'REPT',
        'DAMGA': 'CHAR',
        'KOD': 'CODE',
        'TEMİZLE': 'CLEAN', 'TEMIZLE': 'CLEAN',
        'SABİT': 'FIXED', 'SABIT': 'FIXED',
        'EĞER': 'IF',
        'ÇİFTMİ': 'ISEVEN', 'ÇIFTMI': 'ISEVEN',
        'TEKMİ': 'ISODD', 'TEKMI': 'ISODD',
        'SAYIYSA': 'ISNUMBER',
        'METİNSE': 'ISTEXT', 'METINSE': 'ISTEXT',
        'BOŞSA': 'ISBLANK',
        'HATALIYSA': 'ISERROR',
        'ÇİFT': 'EVEN', 'ÇIFT': 'EVEN',
        'TEK': 'ODD',
        'BUGÜN': 'TODAY',
        'ŞİMDİ': 'NOW', 'ŞIMDI': 'NOW',
        'YIL': 'YEAR',
        'AY': 'MONTH',
        'GÜN': 'DAY',
        'DERECE': 'DEGREES',
        'RADYAN': 'RADIANS',
        'ROMEN': 'ROMAN',
        'VARYANS': 'VAR',
        'STSAPMAS': 'STDEVP',
        'BÜYÜK': 'LARGE',
        'KÜÇÜK': 'SMALL',
        'SİN': 'SIN', 'SIN': 'SIN',
        'KOS': 'COS',
        'ASİN': 'ASIN', 'ASIN': 'ASIN',
        'AKOS': 'ACOS',
        'DÜŞEYARA': 'VLOOKUP',
        'YATAYARA': 'HLOOKUP',
        'ARA': 'LOOKUP',
      };

      translations.forEach((tr, en) {
        expression = expression.replaceAll('$tr(', '$en(');
      });
"""

content = content.replace(eval_old, eval_new)

with open(file_path, 'w') as f:
    f.write(content)
