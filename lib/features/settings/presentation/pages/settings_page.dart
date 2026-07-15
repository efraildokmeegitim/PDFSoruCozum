import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/settings_provider.dart';

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  final _geminiKeyController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final currentKey = ref.read(settingsProvider).geminiApiKey;
    if (currentKey != null) {
      _geminiKeyController.text = currentKey;
    }
  }

  @override
  void dispose() {
    _geminiKeyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ayarlar'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text(
            'Yapay Zeka (AI) Asistanı',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Not alırken başlıkların altını otomatik doldurmak veya metinleri özetletmek için Gemini API anahtarınızı girebilirsiniz. Bu anahtar sadece bu cihazda yerel olarak saklanır.',
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _geminiKeyController,
            decoration: const InputDecoration(
              labelText: 'Google Gemini API Anahtarı',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.key),
            ),
            obscureText: true,
          ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              icon: const Icon(Icons.save),
              label: const Text('Kaydet'),
              onPressed: () {
                ref.read(settingsProvider.notifier).setGeminiApiKey(_geminiKeyController.text.trim());
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Ayarlar kaydedildi.')),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
