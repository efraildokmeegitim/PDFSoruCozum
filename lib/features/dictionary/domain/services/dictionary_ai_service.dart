import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:uuid/uuid.dart';
import '../../../../features/settings/presentation/providers/settings_provider.dart';
import '../../domain/models/dictionary_word.dart';
import '../../presentation/providers/dictionary_provider.dart';

final dictionaryAIServiceProvider = Provider((ref) => DictionaryAIService(ref));

class DictionaryAIService {
  final Ref _ref;
  DictionaryAIService(this._ref);

  Future<void> extractWordsFromPdf(String pdfPath, String pdfId) async {
    final apiKey = _ref.read(settingsProvider).geminiApiKey;
    if (apiKey == null || apiKey.isEmpty) {
      throw Exception('Gemini API anahtarı bulunamadı. Lütfen ayarlardan ekleyin.');
    }

    // 1. Extract text from PDF
    final document = await PdfDocument.openFile(pdfPath);
    final StringBuffer sb = StringBuffer();
    for (int i = 1; i <= document.pages.length; i++) {
      final page = document.pages[i - 1];
      final text = await page.loadText();
      if (text != null) {
        sb.write(text.fullText);
        sb.write('\n');
      }
    }
    final fullText = sb.toString();

    // 2. Prepare Gemini Prompt
    const modelName = 'gemini-1.5-flash';
    final model = GenerativeModel(model: modelName, apiKey: apiKey);

    // Provide existing words to prevent duplicates
    final existingWords = _ref.read(dictionaryProvider).map((w) => w.word).toList();

    final prompt = '''
Sen uzman bir dil öğretmenisin ve öğrencin Türkiye'deki YDS (Yabancı Dil Bilgisi Seviye Tespit Sınavı) sınavına hazırlanıyor. Aşağıda verilen metin içerisinden, YDS sınavı için EN ÖNEMLİ, AKADEMİK veya BİLİNMESİ GEREKEN (çok temel olmayan) kelimeleri ve yapıları (phrasal verbs, idioms, bağlaçlar vb.) çıkarmanı istiyorum. Bu kelimeler tam olarak YDS seviyesinde ve YDS'de sık çıkan türden kelimeler olmalıdır.
Şu kelimeler zaten sözlükte var, bunları TEKRAR EKLEME:
${existingWords.join(", ")}

Lütfen çıkardığın kelimeleri aşağıdaki JSON formatında döndür. JSON bir dizi (array) olmalıdır. Başka hiçbir açıklama yazma.
Örnek JSON formatı:
[
  {
    "word": "significant",
    "translation": "önemli, kayda değer",
    "definition": "Sufficiently great or important to be worthy of attention; noteworthy.",
    "exampleSentence": "There is a significant difference between the two results.",
    "exampleSentenceTranslation": "İki sonuç arasında kayda değer bir fark var.",
    "synonyms": ["important", "notable", "remarkable"],
    "antonyms": ["insignificant", "trivial"]
  }
]

İşte Metin:
$fullText
''';

    // 3. Call Gemini API
    final response = await model.generateContent([Content.text(prompt)]);
    final responseText = response.text;
    if (responseText == null) throw Exception('Yapay zeka yanıt vermedi.');

    // 4. Parse JSON Response
    String jsonString = responseText;
    if (jsonString.contains('```json')) {
      jsonString = jsonString.split('```json')[1].split('```')[0].trim();
    } else if (jsonString.contains('```')) {
      jsonString = jsonString.split('```')[1].split('```')[0].trim();
    }
    
    final List<dynamic> decoded = jsonDecode(jsonString);
    final List<DictionaryWord> newWords = [];
    
    for (var item in decoded) {
      newWords.add(DictionaryWord(
        id: const Uuid().v4(),
        word: item['word'] ?? '',
        translation: item['translation'] ?? '',
        definition: item['definition'] ?? '',
        exampleSentence: item['exampleSentence'] ?? '',
        exampleSentenceTranslation: item['exampleSentenceTranslation'] ?? '',
        synonyms: List<String>.from(item['synonyms'] ?? []),
        antonyms: List<String>.from(item['antonyms'] ?? []),
        sourcePdfId: pdfId,
        createdAt: DateTime.now(),
      ));
    }

    // 5. Save to local dictionary database
    _ref.read(dictionaryProvider.notifier).addWords(newWords);
  }
}
