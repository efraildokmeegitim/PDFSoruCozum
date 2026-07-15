import re

with open('lib/features/pdf_reader/presentation/pages/pdf_reader_page.dart', 'r') as f:
    content = f.read()

sticker_method = """
  void _showStickerPicker() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) {
        final emojis = ['⭐', '❓', '❗', '💡', '👍', '👎', '❌', '✔️', '🔥', '📌', '❤️', '👀', '🧠', '✍️', '💯'];
        return Container(
          padding: const EdgeInsets.all(16),
          height: 300,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Sticker Seç', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              Expanded(
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 5,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                  ),
                  itemCount: emojis.length,
                  itemBuilder: (context, index) {
                    final emoji = emojis[index];
                    return InkWell(
                      onTap: () {
                        ref.read(drawingProvider.notifier).setSticker(emoji);
                        Navigator.pop(context);
                      },
                      borderRadius: BorderRadius.circular(16),
                      child: Center(
                        child: Text(emoji, style: const TextStyle(fontSize: 32)),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

"""

# Insert before Widget _buildiPadToolbar
content = content.replace('  Widget _buildiPadToolbar(BuildContext context, DrawingState state) {', sticker_method + '  Widget _buildiPadToolbar(BuildContext context, DrawingState state) {')

# Add to toolbar
toolbar_button = """          const SizedBox(width: 8),
          _ToolIcon(
            icon: Icons.emoji_emotions_outlined,
            isSelected: state.currentTool == DrawingTool.sticker,
            onTap: _showStickerPicker,
            tooltip: 'Sticker (Çıkartma)',
          ),
"""

content = content.replace("          const SizedBox(width: 16),\n          IconButton(\n            icon: const Icon(Icons.undo),", toolbar_button + "          const SizedBox(width: 16),\n          IconButton(\n            icon: const Icon(Icons.undo),")

with open('lib/features/pdf_reader/presentation/pages/pdf_reader_page.dart', 'w') as f:
    f.write(content)
