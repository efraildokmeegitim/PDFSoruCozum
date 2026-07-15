import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:graphview/GraphView.dart';
import '../../domain/models/workspace_item.dart';
import '../providers/note_provider.dart';

class GraphViewPage extends ConsumerStatefulWidget {
  const GraphViewPage({super.key});

  @override
  ConsumerState<GraphViewPage> createState() => _GraphViewPageState();
}

class _GraphViewPageState extends ConsumerState<GraphViewPage> {
  final Graph graph = Graph()..isTree = false;
  late FruchtermanReingoldAlgorithm algorithm;
  final Map<String, Node> _nodes = {};

  @override
  void initState() {
    super.initState();
    final config = FruchtermanReingoldConfiguration()..iterations = 1000;
    algorithm = FruchtermanReingoldAlgorithm(config);
  }

  void _buildGraph(List<WorkspaceItem> items) {
    graph.nodes.clear();
    graph.edges.clear();
    _nodes.clear();

    // Sadece notları ve klasörleri node olarak ekleyelim
    final validItems = items.where((e) => e.type == ItemType.note || e.type == ItemType.folder).toList();

    // Node'ları oluştur
    for (var item in validItems) {
      final node = Node.Id(item.id);
      _nodes[item.id] = node;
      graph.addNode(node);
    }

    // Klasör hiyerarşisi bağlantılarını ekle (opsiyonel, isterseniz kapatabilirsiniz)
    for (var item in validItems) {
      if (item.parentId != 'root' && _nodes.containsKey(item.parentId)) {
        graph.addEdge(_nodes[item.parentId]!, _nodes[item.id]!, paint: Paint()..color = Colors.grey.withValues(alpha: 0.5)..strokeWidth = 2);
      }
    }

    // Not içeriklerindeki 'noteEmbed' referanslarını bulup bağlantı ekle
    for (var item in validItems) {
      if (item.type == ItemType.note && item.content != null) {
        try {
          final data = jsonDecode(item.content!);
          if (data is Map<String, dynamic> && data.containsKey('delta')) {
            final ops = data['delta'];
            if (ops is List) {
              for (var op in ops) {
                if (op is Map && op.containsKey('insert')) {
                  final insert = op['insert'];
                  if (insert is Map && insert.containsKey('noteEmbed')) {
                    final targetId = insert['noteEmbed'] as String;
                    if (_nodes.containsKey(targetId)) {
                      // Çift yönlü veya tek yönlü referans bağı
                      graph.addEdge(_nodes[item.id]!, _nodes[targetId]!, 
                        paint: Paint()..color = Colors.orangeAccent..strokeWidth = 3);
                    }
                  }
                }
              }
            }
          }
        } catch (_) {
          // JSON parse hatası veya eski formatları yoksay
        }
      }

      // Yeni Zettelkasten bağlantıları (linkedItemIds)
      if (item.type == ItemType.note && item.linkedItemIds.isNotEmpty) {
        for (var linkedId in item.linkedItemIds) {
          if (_nodes.containsKey(linkedId)) {
            graph.addEdge(_nodes[item.id]!, _nodes[linkedId]!,
                paint: Paint()
                  ..color = Colors.greenAccent
                  ..strokeWidth = 2);
          }
        }
      }
    }
  }

  Color _parseColor(String hexString) {
    final buffer = StringBuffer();
    if (hexString.length == 6 || hexString.length == 7) buffer.write('ff');
    buffer.write(hexString.replaceFirst('#', ''));
    return Color(int.parse(buffer.toString(), radix: 16));
  }

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(workspaceProvider);
    final validItems = items.where((e) => e.type == ItemType.note || e.type == ItemType.folder).toList();

    if (validItems.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Ağ Görünümü (Graph View)')),
        body: const Center(child: Text('Görüntülenecek öğe yok. Yeni bir not veya klasör oluşturun.')),
      );
    }

    _buildGraph(items);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ağ Görünümü (Graph View)'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => setState(() {}),
            tooltip: 'Yenile',
          ),
        ],
      ),
      body: InteractiveViewer(
        constrained: false,
        boundaryMargin: const EdgeInsets.all(100),
        minScale: 0.1,
        maxScale: 5.6,
        child: Container(
          width: 3000,
          height: 3000,
          color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
          child: const Center(child: Text('GraphView Disabled')),
        ),
      ),
    );
  }
}
