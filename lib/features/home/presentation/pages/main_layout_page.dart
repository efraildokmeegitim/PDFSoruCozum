import 'dart:ui';
import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:window_manager/window_manager.dart';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart' as fp;
import 'package:path_provider/path_provider.dart';
import '../../../notes/presentation/providers/note_provider.dart';
import '../../../notes/domain/models/workspace_item.dart';
import '../../../library/presentation/pages/library_page.dart';
import '../../../notes/presentation/pages/note_editor_page.dart';
import '../../../pdf_reader/presentation/pages/pdf_reader_page.dart';
import '../../../pdf_reader/presentation/providers/drawing_provider.dart';
import '../../../pdf_reader/domain/models/stroke_model.dart' as pdf_stroke;
import '../../../canvas/presentation/pages/canvas_editor_page.dart';
import '../../../library/domain/models/pdf_document.dart' as pdf_model;
import '../../../../core/utils/file_opener.dart';
import '../../../search/presentation/widgets/global_search_dialog.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../../../../core/theme/theme_provider.dart';
import '../../../../features/settings/presentation/pages/settings_page.dart';
import '../../../../features/flashcards/presentation/pages/flashcard_review_page.dart';
import '../../../../features/notes/presentation/pages/tag_view_page.dart';
import '../../../../features/dictionary/domain/services/dictionary_ai_service.dart';
import '../../../../features/dictionary/presentation/pages/dictionary_page.dart';
import '../../../../features/notes/presentation/pages/question_bank_page.dart';
import '../../../tools/presentation/widgets/floating_calculator.dart';

import '../widgets/pomodoro_widget.dart';
import '../widgets/premium_grid_items.dart';

class MainLayoutPage extends ConsumerStatefulWidget {
  const MainLayoutPage({super.key});

  @override
  ConsumerState<MainLayoutPage> createState() => _MainLayoutPageState();
}

class _MainLayoutPageState extends ConsumerState<MainLayoutPage> with WindowListener {
  bool _isBrowserOpen = false;
  bool _showSidebar = true;
  bool _isCalculatorVisible = false;
  String? _selectedRootId;

  void _toggleBrowser() {
    setState(() {
      _isBrowserOpen = !_isBrowserOpen;
    });
  }

  @override
  void initState() {
    super.initState();
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      windowManager.addListener(this);
    }
  }

  @override
  void dispose() {
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      windowManager.removeListener(this);
    }
    super.dispose();
  }

  @override
  void onWindowClose() async {
    bool isPreventClose = await windowManager.isPreventClose();
    if (!mounted) return;
    if (isPreventClose) {
      final shouldClose = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Çıkış'),
          content: const Text('Uygulamayı kapatmak istediğinize emin misiniz?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('İptal'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('Kapat'),
            ),
          ],
        ),
      );
      if (shouldClose == true) {
        await windowManager.destroy();
      }
    }
  }

  Future<void> _importPdf(String parentId) async {
    try {
      final result = await fp.FilePicker.pickFiles(
        type: fp.FileType.custom,
        allowedExtensions: ['pdf'],
      );
      if (result != null && result.files.single.path != null) {
        final sourcePath = result.files.single.path!;
        final originalName = result.files.single.name;
        
        final docsDir = await getApplicationDocumentsDirectory();
        final timestamp = DateTime.now().millisecondsSinceEpoch;
        final targetPath = '${docsDir.path}/pdfsorucozum/${timestamp}_$originalName';
        
        final targetDir = Directory('${docsDir.path}/pdfsorucozum');
        if (!targetDir.existsSync()) {
          targetDir.createSync(recursive: true);
        }
        
        await File(sourcePath).copy(targetPath);
        
        final cleanName = originalName.endsWith('.pdf') ? originalName.substring(0, originalName.length - 4) : originalName;
        
        final newItem = await ref.read(workspaceProvider.notifier).addItem(cleanName, ItemType.pdf, parentId: parentId, content: targetPath);
        ref.read(activeItemProvider.notifier).setItem(newItem);
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('PDF yüklenemedi: $e')));
    }
  }

  void _showSearchDialog() {
    showDialog(
      context: context,
      builder: (context) => const GlobalSearchDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeItem = ref.watch(activeItemProvider);
    final items = ref.watch(workspaceProvider);

    final rootFolders = items.where((e) => e.parentId == 'root' && e.type == ItemType.folder).toList()
      ..sort((a, b) {
        if (a.orderIndex != b.orderIndex) return a.orderIndex.compareTo(b.orderIndex);
        return a.createdAt.compareTo(b.createdAt);
      });
    
    // Check if in PDF Focus Mode
    bool isFocusMode = false;
    if (activeItem != null && activeItem.type == ItemType.pdf) {
      final drawingState = ref.watch(drawingProvider);
      isFocusMode = drawingState.currentTool == pdf_stroke.DrawingTool.focus;
    }
    
    // Auto-select first root folder
    if (_selectedRootId == null && rootFolders.isNotEmpty) {
      _selectedRootId = rootFolders.first.id;
    } else if (_selectedRootId != null && !rootFolders.any((r) => r.id == _selectedRootId)) {
      _selectedRootId = rootFolders.isNotEmpty ? rootFolders.first.id : null;
    }

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        LogicalKeySet(Platform.isMacOS ? LogicalKeyboardKey.meta : LogicalKeyboardKey.control, LogicalKeyboardKey.keyK): _showSearchDialog,
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: Stack(
            children: [
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: Theme.of(context).brightness == Brightness.dark 
                        ? [const Color(0xFF1F1C2C), const Color(0xFF928DAB).withValues(alpha: 0.2)]
                        : [const Color(0xFFFDFBFB), const Color(0xFFEBEDEE)],
                  )
                ),
                child: Column(
                  children: [
                    if (!isFocusMode) _buildTopToolbar(),
                    if (!isFocusMode) _buildRootTabBar(rootFolders),
                    Expanded(
                      child: Row(
                        children: [
                          if (_showSidebar && _selectedRootId != null && !isFocusMode) _buildSidebarTree(items, _selectedRootId!),
                          Expanded(
                            child: _buildMainContent(activeItem),
                          ),
                          if (_isBrowserOpen && !isFocusMode) _buildBrowserPanel(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (_isCalculatorVisible)
                FloatingCalculator(
                  onClose: () => setState(() => _isCalculatorVisible = false),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopToolbar() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            height: 52,
            decoration: BoxDecoration(
              color: isDark ? Colors.black.withValues(alpha: 0.3) : Colors.white.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: Colors.white.withValues(alpha: 0.2), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                )
              ]
            ),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
          IconButton(
            icon: const Icon(Icons.home, size: 22),
            tooltip: 'Ana Sayfa (Klasörler)',
            onPressed: () {
              ref.read(activeItemProvider.notifier).setItem(null);
            },
          ),
          const SizedBox(width: 8),
          const Icon(Icons.book, size: 20),
          const SizedBox(width: 8),
          const Text('Kişisel Not Defteri', style: TextStyle(fontWeight: FontWeight.bold)),
          const Spacer(),
          IconButton(
            icon: Icon(Icons.calculate, color: _isCalculatorVisible ? Colors.blue : null),
            tooltip: 'Hesap Makinesi',
            onPressed: () {
              setState(() => _isCalculatorVisible = !_isCalculatorVisible);
            },
          ),
          const PomodoroWidget(),
          IconButton(
            icon: Icon(_showSidebar ? Icons.view_sidebar : Icons.view_sidebar_outlined, size: 20),
            onPressed: () {
              setState(() {
                _showSidebar = !_showSidebar;
              });
            },
            tooltip: 'Sol Paneli Göster/Gizle',
          ),
          const SizedBox(width: 8),
          IconButton(icon: const Icon(Icons.search, size: 20), onPressed: _showSearchDialog, tooltip: 'Ara (Ctrl+K)'),
          IconButton(icon: const Icon(Icons.public, size: 20), onPressed: _toggleBrowser, tooltip: 'Araştırma Tarayıcısı'),
          IconButton(icon: const Icon(Icons.menu_book, size: 20), onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DictionaryPage())), tooltip: 'Sözlük'),
          IconButton(icon: const Icon(Icons.style, size: 20), onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const FlashcardReviewPage())), tooltip: 'Bilgi Kartları'),
          IconButton(icon: const Icon(Icons.picture_as_pdf, size: 20), onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LibraryPage())), tooltip: 'Tüm PDF\'ler'),
          IconButton(icon: const Icon(Icons.settings, size: 20), onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsPage())), tooltip: 'Ayarlar'),
          PopupMenuButton<AppThemeMode>(
            icon: const Icon(Icons.palette_outlined, size: 20),
            tooltip: 'Tema Seçimi',
            onSelected: (mode) => ref.read(themeProvider.notifier).setTheme(mode),
            itemBuilder: (context) => [
              const PopupMenuItem(value: AppThemeMode.light, child: Text('Açık Tema')),
              const PopupMenuItem(value: AppThemeMode.dark, child: Text('Koyu Tema')),
              const PopupMenuItem(value: AppThemeMode.sepia, child: Text('Sepya')),
              const PopupMenuItem(value: AppThemeMode.midnight, child: Text('Gece Mavisi')),
              const PopupMenuItem(value: AppThemeMode.pastel, child: Text('Pastel (Pembe)')),
              const PopupMenuItem(value: AppThemeMode.hacker, child: Text('Hacker (Neon)')),
            ],
          ),
            ],
          ),
        ),
      ),
      ),
    );
  }

  Widget _buildRootTabBar(List<WorkspaceItem> sections) {
    return Container(
      height: 40,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        border: Border(bottom: BorderSide(color: Theme.of(context).dividerColor)),
      ),
      child: Row(
        children: [
          Expanded(
            child: sections.isEmpty
                ? Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: TextButton.icon(
                        icon: const Icon(Icons.add),
                        label: const Text('Yeni Ana Defter Ekle'),
                        onPressed: () async {
                          final newItem = await ref.read(workspaceProvider.notifier).addItem('Yeni Defter', ItemType.folder, parentId: 'root');
                          setState(() => _selectedRootId = newItem.id);
                        },
                      ),
                    ),
                  )
                : ReorderableListView.builder(
                    scrollDirection: Axis.horizontal,
                    buildDefaultDragHandles: false,
                    onReorder: (oldIndex, newIndex) {
                      if (oldIndex < newIndex) {
                        newIndex -= 1;
                      }
                      final newSections = List<WorkspaceItem>.from(sections);
                      final item = newSections.removeAt(oldIndex);
                      newSections.insert(newIndex, item);
                      ref.read(workspaceProvider.notifier).reorderItems(newSections);
                    },
                    itemCount: sections.length,
                    itemBuilder: (context, index) {
                      final section = sections[index];
                      final isSelected = _selectedRootId == section.id;
                      final color = section.color != null ? _parseColor(section.color!) : Colors.orangeAccent;
                      return ReorderableDragStartListener(
                        key: ValueKey(section.id),
                        index: index,
                        child: InkWell(
                          onTap: () {
                            setState(() {
                              _selectedRootId = section.id;
                            });
                          },
                          child: Container(
                            margin: const EdgeInsets.only(top: 4, right: 2, left: 2),
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
                            decoration: BoxDecoration(
                              color: isSelected ? color.withValues(alpha: 0.9) : color.withValues(alpha: 0.4),
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(12),
                                topRight: Radius.circular(12),
                              ),
                              border: Border.all(
                                color: isSelected ? color : Theme.of(context).dividerColor.withValues(alpha: 0.5),
                                width: 1,
                              ),
                            ),
                            child: Center(
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    section.name,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: isSelected ? (color.computeLuminance() > 0.5 ? Colors.black87 : Colors.white) : Theme.of(context).textTheme.bodyMedium?.color,
                                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Theme(
                                    data: Theme.of(context).copyWith(
                                      iconTheme: IconThemeData(color: isSelected ? (color.computeLuminance() > 0.5 ? Colors.black87 : Colors.white) : null)
                                    ),
                                    child: _buildRootPopupMenu(section, iconSize: 14),
                                  )
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          if (sections.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.add, size: 18),
              onPressed: () async {
                final newItem = await ref.read(workspaceProvider.notifier).addItem('Yeni Defter', ItemType.folder, parentId: 'root');
                setState(() => _selectedRootId = newItem.id);
              },
              tooltip: 'Yeni Ana Defter Ekle',
            ),
        ],
      ),
    );
  }

  Widget _buildRootPopupMenu(WorkspaceItem item, {double iconSize = 16}) {
    return PopupMenuButton<String>(
      icon: Icon(Icons.more_vert, size: iconSize),
      tooltip: 'Seçenekler',
      padding: EdgeInsets.zero,
      onSelected: (value) {
        if (value == 'rename') {
          _showRenameDialog(item);
        } else if (value == 'color') {
          _showColorDialog(item);
        } else if (value == 'delete') {
          ref.read(workspaceProvider.notifier).deleteItem(item.id);
          if (ref.read(activeItemProvider)?.id == item.id) {
            ref.read(activeItemProvider.notifier).setItem(null);
          }
          if (_selectedRootId == item.id) {
            setState(() => _selectedRootId = null);
          }
        } else if (value == 'extract_dictionary') {
          _extractDictionary(item);
        }
      },
      itemBuilder: (context) => [
        if (item.type == ItemType.pdf)
          const PopupMenuItem(value: 'extract_dictionary', child: Text('Sözlüğe Önemli Kelimeleri Çıkar', style: TextStyle(fontSize: 13))),
        const PopupMenuItem(value: 'rename', child: Text('Yeniden Adlandır', style: TextStyle(fontSize: 13))),
        const PopupMenuItem(value: 'color', child: Text('Renk Seç', style: TextStyle(fontSize: 13))),
        const PopupMenuItem(value: 'delete', child: Text('Sil', style: TextStyle(color: Colors.red, fontSize: 13))),
      ],
    );
  }

  void _extractDictionary(WorkspaceItem item) async {
    if (item.content == null || item.content!.isEmpty) return;
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Sözlük oluşturuluyor, lütfen bekleyin... (Bu işlem PDF boyutuna göre biraz zaman alabilir)')),
    );

    try {
      final service = ref.read(dictionaryAIServiceProvider);
      await service.extractWordsFromPdf(item.content!, item.id);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Kelimeler başarıyla sözlüğe eklendi!'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Hata: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _showRenameDialog(WorkspaceItem item) {
    final controller = TextEditingController(text: item.name);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Yeniden Adlandır'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'Yeni ad'),
          autofocus: true,
          onSubmitted: (value) {
            if (value.trim().isNotEmpty) {
              ref.read(workspaceProvider.notifier).renameItem(item.id, value.trim());
            }
            Navigator.pop(context);
          },
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('İptal')),
          TextButton(
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                ref.read(workspaceProvider.notifier).renameItem(item.id, controller.text.trim());
              }
              Navigator.pop(context);
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
  }

  void _showColorDialog(WorkspaceItem item) {
    final colors = {
      'Kırmızı': '#F44336', 'Pembe': '#E91E63', 'Mor': '#9C27B0',
      'Koyu Mavi': '#3F51B5', 'Mavi': '#2196F3', 'Cam Göbeği': '#00BCD4',
      'Yeşil': '#4CAF50', 'Sarı': '#FFEB3B', 'Turuncu': '#FF9800',
      'Gri': '#9E9E9E', 'Siyah': '#000000',
    };

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Renk Seç'),
        content: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            InkWell(
              onTap: () {
                ref.read(workspaceProvider.notifier).updateItemColor(item.id, null);
                Navigator.pop(context);
              },
              child: Container(
                width: 40, height: 40,
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.grey)),
                child: const Icon(Icons.format_color_reset),
              ),
            ),
            ...colors.entries.map((e) => InkWell(
              onTap: () {
                ref.read(workspaceProvider.notifier).updateItemColor(item.id, e.value);
                Navigator.pop(context);
              },
              child: Container(
                width: 40, height: 40,
                decoration: BoxDecoration(shape: BoxShape.circle, color: _parseColor(e.value)),
                child: item.color == e.value ? const Icon(Icons.check, color: Colors.white) : null,
              ),
            )),
          ],
        ),
      ),
    );
  }

  Widget _buildSidebarTree(List<WorkspaceItem> items, String currentRootId) {
    final rootItems = items.where((e) => e.parentId == currentRootId).toList();
    final currentRoot = items.where((e) => e.id == currentRootId).firstOrNull;
    final rootName = currentRoot?.name ?? 'GEZGİN';

    return Container(
      width: 260,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLowest,
        borderRadius: const BorderRadius.only(
          topRight: Radius.circular(16),
          bottomRight: Radius.circular(16),
        ),
        border: Border(right: BorderSide(color: Theme.of(context).dividerColor)),
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: FilledButton.icon(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const QuestionBankPage())),
              icon: const Icon(Icons.style, size: 18),
              label: const Text('Soru Bankam'),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                Expanded(child: Text(rootName.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.grey), maxLines: 1, overflow: TextOverflow.ellipsis)),
                IconButton(
                  icon: const Icon(Icons.create_new_folder, size: 18),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  tooltip: 'Yeni Klasör Ekle',
                  onPressed: () {
                    ref.read(workspaceProvider.notifier).addItem('Yeni Klasör', ItemType.folder, parentId: currentRootId);
                  },
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.note_add, size: 18),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  tooltip: 'Yeni Not Ekle',
                  onPressed: () async {
                    final newItem = await ref.read(workspaceProvider.notifier).addItem('Yeni Not', ItemType.note, parentId: currentRootId);
                    ref.read(activeItemProvider.notifier).setItem(newItem);
                  },
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const FaIcon(FontAwesomeIcons.fileExcel, size: 18),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  tooltip: 'Yeni Tablo Ekle',
                  onPressed: () async {
                    final newItem = await ref.read(workspaceProvider.notifier).addItem('Yeni Tablo', ItemType.spreadsheet, parentId: currentRootId, content: '{"columns":[],"rows":[]}');
                    ref.read(activeItemProvider.notifier).setItem(newItem);
                  },
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.picture_as_pdf, size: 18),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  tooltip: 'PDF İçe Aktar',
                  onPressed: () => _importPdf(currentRootId),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: DragTarget<WorkspaceItem>(
              onWillAcceptWithDetails: (details) => details.data.parentId != currentRootId,
              onAcceptWithDetails: (details) {
                ref.read(workspaceProvider.notifier).moveItem(details.data.id, currentRootId);
              },
              builder: (context, candidateData, rejectedData) {
                return Container(
                  color: candidateData.isNotEmpty ? Theme.of(context).colorScheme.primaryContainer.withOpacity(0.2) : Colors.transparent,
                  child: ListView.builder(
                    itemCount: rootItems.length,
                    itemBuilder: (context, index) {
                      return _WorkspaceTreeItemWidget(
                        item: rootItems[index],
                        allItems: items,
                        level: 0,
                        visitedIds: const {},
                      );
                    },
                  ),
                );
              }
            ),
          ),
          const Divider(height: 1),
          // Etiketler Bölümü
          Container(
            padding: const EdgeInsets.all(8),
            color: Theme.of(context).colorScheme.surfaceContainer,
            child: Row(
              children: [
                const Icon(Icons.tag, size: 16, color: Colors.grey),
                const SizedBox(width: 4),
                const Expanded(
                  child: Text('ETİKETLER', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.grey)),
                ),
              ],
            ),
          ),
          Container(
            height: 150,
            color: Theme.of(context).colorScheme.surfaceContainer,
            child: Builder(
              builder: (context) {
                final allTags = items.expand((item) => item.tags).toSet().toList()..sort();
                if (allTags.isEmpty) {
                  return const Center(
                    child: Text('Henüz etiket yok.', style: TextStyle(color: Colors.grey, fontSize: 12)),
                  );
                }
                return ListView.builder(
                  itemCount: allTags.length,
                  itemBuilder: (context, index) {
                    final tag = allTags[index];
                    return InkWell(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => TagViewPage(tag: tag)),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        child: Text('#$tag', style: const TextStyle(color: Colors.blueAccent)),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBrowserPanel() {
    return Expanded(
      flex: 1,
      child: Container(
        decoration: BoxDecoration(
          border: Border(left: BorderSide(color: Theme.of(context).dividerColor)),
        ),
        child: Column(
          children: [
            Container(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                children: [
                  const Icon(Icons.public, size: 18),
                  const SizedBox(width: 8),
                  const Expanded(child: Text('Araştırma Tarayıcısı', style: TextStyle(fontWeight: FontWeight.bold))),
                  IconButton(
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: _toggleBrowser,
                  ),
                ],
              ),
            ),
            const Expanded(
              child: Center(child: Text('Dahili web tarayıcı masaüstünde desteklenmiyor. Harici bir tarayıcı kullanın.')),
            ),
          ],
        ),
      ),
    );
  }


  Widget _buildMainContent(WorkspaceItem? activeItem) {
    if (activeItem != null && activeItem.type == ItemType.note) {
      return NoteEditorPage(key: ValueKey(activeItem.id), note: activeItem);
    } else if (activeItem != null && activeItem.type == ItemType.canvas) {
      return CanvasEditorPage(key: ValueKey(activeItem.id), note: activeItem);
    } else if (activeItem != null && activeItem.type == ItemType.pdf) {
      final doc = pdf_model.PdfDocument(
        id: activeItem.id,
        name: activeItem.name,
        filePath: activeItem.content ?? '',
        addedAt: activeItem.createdAt,
        lastOpenedAt: activeItem.updatedAt,
      );
      return PdfReaderPage(key: ValueKey(activeItem.id), document: doc);
    } else {
      // Gösterilecek Klasörü Belirle (Eğer null ise kök klasörü göster)
      final parentId = activeItem?.id ?? _selectedRootId ?? 'root';
      final items = ref.watch(workspaceProvider);
      final children = items.where((e) => e.parentId == parentId).toList();
      
      return Container(
        color: Theme.of(context).colorScheme.surface,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Text(
                activeItem?.name ?? 'Ana Sayfa', 
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)
              ),
            ),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 180,
                  mainAxisSpacing: 24,
                  crossAxisSpacing: 24,
                  childAspectRatio: 0.8,
                ),
                itemCount: children.length,
                itemBuilder: (context, index) {
                  final item = children[index];
                  final isFolder = item.type == ItemType.folder;
                  final color = item.color != null ? _parseColor(item.color!) : (isFolder ? Colors.blue : Colors.grey);
                  
                  if (isFolder) {
                    final folderChildren = items.where((e) => e.parentId == item.id).toList();
                    return PremiumFolderWidget(
                      name: item.name, 
                      color: color, 
                      onTap: () {
                        if (item.type == ItemType.spreadsheet) {
                          FileOpener.openWorkspaceItem(item);
                        } else {
                          ref.read(activeItemProvider.notifier).setItem(item);
                        }
                      },
                    );
                  } else {
                    return PremiumNoteWidget(
                      name: item.name, 
                      color: color, 
                      onTap: () {
                        if (item.type == ItemType.spreadsheet) {
                          FileOpener.openWorkspaceItem(item);
                        } else {
                          ref.read(activeItemProvider.notifier).setItem(item);
                        }
                      },
                    );
                  }
                },
              ),
            ),
          ],
        ),
      );
    }
  }

  Color _parseColor(String hexString) {
    final buffer = StringBuffer();
    if (hexString.length == 6 || hexString.length == 7) buffer.write('ff');
    buffer.write(hexString.replaceFirst('#', ''));
    return Color(int.parse(buffer.toString(), radix: 16));
  }
}

class _WorkspaceTreeItemWidget extends ConsumerStatefulWidget {
  final WorkspaceItem item;
  final List<WorkspaceItem> allItems;
  final int level;
  final Set<String> visitedIds;

  const _WorkspaceTreeItemWidget({
    required this.item,
    required this.allItems,
    required this.level,
    required this.visitedIds,
  });

  @override
  ConsumerState<_WorkspaceTreeItemWidget> createState() => _WorkspaceTreeItemWidgetState();
}

class _WorkspaceTreeItemWidgetState extends ConsumerState<_WorkspaceTreeItemWidget> {
  bool _isExpanded = false;

  void _extractDictionary(BuildContext context, WorkspaceItem item) async {
    if (item.content == null || item.content!.isEmpty) return;
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Sözlük oluşturuluyor, lütfen bekleyin... (Bu işlem PDF boyutuna göre biraz zaman alabilir)')),
    );

    try {
      final service = ref.read(dictionaryAIServiceProvider);
      await service.extractWordsFromPdf(item.content!, item.id);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Kelimeler başarıyla sözlüğe eklendi!'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Hata: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _showRenameDialog(BuildContext context, WorkspaceItem item) {
    final controller = TextEditingController(text: item.name);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Yeniden Adlandır'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'Yeni ad'),
          autofocus: true,
          onSubmitted: (value) {
            if (value.trim().isNotEmpty) {
              ref.read(workspaceProvider.notifier).renameItem(item.id, value.trim());
            }
            Navigator.pop(context);
          },
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('İptal')),
          TextButton(
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                ref.read(workspaceProvider.notifier).renameItem(item.id, controller.text.trim());
              }
              Navigator.pop(context);
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
  }

  void _showColorDialog(BuildContext context, WorkspaceItem item) {
    final colors = {
      'Kırmızı': '#F44336', 'Pembe': '#E91E63', 'Mor': '#9C27B0',
      'Koyu Mavi': '#3F51B5', 'Mavi': '#2196F3', 'Cam Göbeği': '#00BCD4',
      'Yeşil': '#4CAF50', 'Sarı': '#FFEB3B', 'Turuncu': '#FF9800',
      'Gri': '#9E9E9E', 'Siyah': '#000000',
    };

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Renk Seç'),
        content: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            InkWell(
              onTap: () {
                ref.read(workspaceProvider.notifier).updateItemColor(item.id, null);
                Navigator.pop(context);
              },
              child: Container(
                width: 40, height: 40,
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.grey)),
                child: const Icon(Icons.format_color_reset),
              ),
            ),
            ...colors.entries.map((e) => InkWell(
              onTap: () {
                ref.read(workspaceProvider.notifier).updateItemColor(item.id, e.value);
                Navigator.pop(context);
              },
              child: Container(
                width: 40, height: 40,
                decoration: BoxDecoration(shape: BoxShape.circle, color: _parseColor(e.value)),
                child: item.color == e.value ? const Icon(Icons.check, color: Colors.white) : null,
              ),
            )),
          ],
        ),
      ),
    );
  }

  Color _parseColor(String hexString) {
    final buffer = StringBuffer();
    if (hexString.length == 6 || hexString.length == 7) buffer.write('ff');
    buffer.write(hexString.replaceFirst('#', ''));
    return Color(int.parse(buffer.toString(), radix: 16));
  }

  void _showContextMenu(BuildContext context, Offset position) {
    showMenu(
      context: context,
      position: RelativeRect.fromLTRB(position.dx, position.dy, position.dx, position.dy),
      items: [
        if (widget.item.type == ItemType.folder)
          const PopupMenuItem(
            value: 'new_folder',
            child: Text('Yeni Alt Klasör', style: TextStyle(fontSize: 13)),
          ),
        if (widget.item.type == ItemType.folder)
          const PopupMenuItem(
            value: 'new_note',
            child: Text('Yeni Not', style: TextStyle(fontSize: 13)),
          ),
        if (widget.item.type == ItemType.pdf)
          const PopupMenuItem(
            value: 'extract_dictionary',
            child: Text('Sözlüğe Önemli Kelimeleri Çıkar', style: TextStyle(fontSize: 13)),
          ),
        const PopupMenuItem(value: 'rename', child: Text('Yeniden Adlandır', style: TextStyle(fontSize: 13))),
        const PopupMenuItem(value: 'color', child: Text('Renk Seç', style: TextStyle(fontSize: 13))),
        const PopupMenuItem(value: 'delete', child: Text('Sil', style: TextStyle(color: Colors.red, fontSize: 13))),
      ],
    ).then((value) async {
      if (value == 'rename') {
        _showRenameDialog(context, widget.item);
      } else if (value == 'color') {
        _showColorDialog(context, widget.item);
      } else if (value == 'delete') {
        ref.read(workspaceProvider.notifier).deleteItem(widget.item.id);
        if (ref.read(activeItemProvider)?.id == widget.item.id) {
          ref.read(activeItemProvider.notifier).setItem(null);
        }
      } else if (value == 'extract_dictionary') {
        _extractDictionary(context, widget.item);
      } else if (value == 'new_folder') {
        await ref.read(workspaceProvider.notifier).addItem('Yeni Klasör', ItemType.folder, parentId: widget.item.id);
        if (mounted) setState(() => _isExpanded = true);
      } else if (value == 'new_note') {
        final newItem = await ref.read(workspaceProvider.notifier).addItem('Yeni Not', ItemType.canvas, parentId: widget.item.id);
        if (mounted) setState(() => _isExpanded = true);
        ref.read(activeItemProvider.notifier).setItem(newItem);
      }
    });
  }

  Widget _getIconWidget(ItemType type, bool isExpanded, {double size = 16, Color? color}) {
    switch (type) {
      case ItemType.folder:
        return Icon(isExpanded ? Icons.folder_open : Icons.folder, size: size, color: color);
      case ItemType.note:
        return Icon(Icons.description, size: size, color: color);
      case ItemType.canvas:
        return Icon(Icons.draw, size: size, color: color);
      case ItemType.spreadsheet:
        return FaIcon(FontAwesomeIcons.fileExcel, size: size, color: color);
      case ItemType.pdf:
        return Icon(Icons.picture_as_pdf, size: size, color: color);
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeItem = ref.watch(activeItemProvider);
    final isSelected = activeItem?.id == widget.item.id;
    
    // Prevent infinite recursion loops by checking if we already visited this node
    final currentVisited = Set<String>.from(widget.visitedIds)..add(widget.item.id);
    
    final children = widget.allItems.where((e) => 
      e.parentId == widget.item.id && !currentVisited.contains(e.id)
    ).toList();
    
    final hasChildren = children.isNotEmpty;

    final color = widget.item.color != null ? _parseColor(widget.item.color!) : (widget.item.type == ItemType.folder ? Colors.amber : Colors.blue);

    Widget content = InkWell(
      onTap: () {
        if (widget.item.type == ItemType.folder) {
          setState(() => _isExpanded = !_isExpanded);
        } else {
          ref.read(activeItemProvider.notifier).setItem(widget.item);
        }
      },
      onSecondaryTapDown: (details) => _showContextMenu(context, details.globalPosition),
      onLongPress: () {
        final renderBox = context.findRenderObject() as RenderBox;
        _showContextMenu(context, renderBox.localToGlobal(Offset.zero));
      },
      child: Container(
        color: isSelected ? Theme.of(context).colorScheme.primaryContainer.withOpacity(0.5) : Colors.transparent,
        padding: EdgeInsets.only(left: 8.0 + (widget.level * 16.0), right: 8, top: 6, bottom: 6),
        child: Row(
          children: [
            if (widget.item.type == ItemType.folder)
              Icon(
                hasChildren ? (_isExpanded ? Icons.keyboard_arrow_down : Icons.keyboard_arrow_right) : Icons.circle,
                size: 14,
                color: hasChildren ? Theme.of(context).iconTheme.color : Colors.transparent,
              )
            else
              const SizedBox(width: 14),
            const SizedBox(width: 6),
            _getIconWidget(widget.item.type, _isExpanded, size: 16, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                widget.item.name,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected ? Theme.of(context).colorScheme.onPrimaryContainer : null,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );

    // Make Draggable
    final draggableContent = content;
    content = Draggable<WorkspaceItem>(
      data: widget.item,
      feedback: Material(
        elevation: 4,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          color: Theme.of(context).colorScheme.surfaceContainer,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _getIconWidget(widget.item.type, false, size: 16, color: color),
              const SizedBox(width: 8),
              Text(widget.item.name),
            ],
          ),
        ),
      ),
      childWhenDragging: Opacity(
        opacity: 0.5,
        child: draggableContent,
      ),
      child: draggableContent,
    );

    // Make DragTarget if it is a folder
    if (widget.item.type == ItemType.folder) {
      final dropTargetContent = content;
      content = DragTarget<WorkspaceItem>(
        onWillAcceptWithDetails: (details) {
          if (details.data.id == widget.item.id) return false;
          if (details.data.parentId == widget.item.id) return false;
          
          // Deep cycle detection
          bool isDescendant(String potentialAncestorId, String itemId, [Set<String>? visited]) {
            visited ??= {};
            if (itemId.isEmpty || itemId == 'root') return false;
            if (visited.contains(itemId)) return false; // Zaten ziyaret edildiyse (döngü varsa) çık
            visited.add(itemId);
            
            final item = widget.allItems.where((e) => e.id == itemId).firstOrNull;
            if (item == null) return false;
            if (item.parentId == potentialAncestorId) return true;
            return isDescendant(potentialAncestorId, item.parentId, visited);
          }
          
          if (isDescendant(details.data.id, widget.item.id)) return false;

          return true;
        },
        onAcceptWithDetails: (details) {
          ref.read(workspaceProvider.notifier).moveItem(details.data.id, widget.item.id);
          setState(() => _isExpanded = true);
        },
        builder: (context, candidateData, rejectedData) {
          return Container(
            color: candidateData.isNotEmpty ? Theme.of(context).colorScheme.primaryContainer.withOpacity(0.3) : Colors.transparent,
            child: dropTargetContent,
          );
        },
      );
    }

    if (widget.item.type != ItemType.folder || !_isExpanded || children.isEmpty) {
      return content;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        content,
        if (_isExpanded)
          ...children.map((child) => _WorkspaceTreeItemWidget(
            item: child,
            allItems: widget.allItems,
            level: widget.level + 1,
            visitedIds: currentVisited,
          )),
      ],
    );
  }
}
