import re

file_path = 'lib/features/notes/presentation/pages/spreadsheet_editor_page.dart'
with open(file_path, 'r') as f:
    content = f.read()

# Add fl_chart import
if "import 'package:fl_chart/fl_chart.dart';" not in content:
    content = content.replace("import 'package:pluto_grid/pluto_grid.dart';", "import 'package:pluto_grid/pluto_grid.dart';\nimport 'package:fl_chart/fl_chart.dart';")

# State variables for Chart
if "String _chartType = 'bar';" not in content:
    content = content.replace("  List<PlutoRow> rows = [];\n", "  List<PlutoRow> rows = [];\n  String _chartType = 'bar';\n  String? _xColumnField;\n  String? _yColumnField;\n")

# Update TabController length
if "TabController(length: 3" in content:
    content = content.replace("TabController(length: 3", "TabController(length: 4")

# Add Chart Tab
if "text: 'Grafik'" not in content:
    tab_old = """          tabs: const [
            Tab(icon: Icon(Icons.grid_on), text: 'Tablo'),
            Tab(icon: Icon(Icons.view_kanban), text: 'Kanban'),
            Tab(icon: Icon(Icons.calendar_month), text: 'Takvim'),
          ],"""
    tab_new = """          tabs: const [
            Tab(icon: Icon(Icons.grid_on), text: 'Tablo'),
            Tab(icon: Icon(Icons.pie_chart), text: 'Grafik'),
            Tab(icon: Icon(Icons.view_kanban), text: 'Kanban'),
            Tab(icon: Icon(Icons.calendar_month), text: 'Takvim'),
          ],"""
    content = content.replace(tab_old, tab_new)

# Add Chart View to TabBarView
if "_buildChartView()" not in content:
    view_old = """            children: [
              _buildTableView(),
              _buildKanbanView(),
              _buildCalendarView(),
            ],"""
    view_new = """            children: [
              _buildTableView(),
              _buildChartView(),
              _buildKanbanView(),
              _buildCalendarView(),
            ],"""
    content = content.replace(view_old, view_new)


chart_view_code = """
  // CHART VIEW
  Widget _buildChartView() {
    if (columns.isEmpty) {
      return const Center(child: Text('Grafik oluşturmak için önce tabloya sütun ekleyin.'));
    }

    // Assign default axes if not set
    if (_xColumnField == null || !columns.any((c) => c.field == _xColumnField)) {
      _xColumnField = columns.first.field;
    }
    
    // Find first number column for Y axis
    if (_yColumnField == null || !columns.any((c) => c.field == _yColumnField)) {
      final numCol = columns.where((c) => c.type.isNumber).firstOrNull;
      if (numCol != null) {
        _yColumnField = numCol.field;
      } else {
        _yColumnField = columns.first.field;
      }
    }

    final xColObj = columns.firstWhere((c) => c.field == _xColumnField, orElse: () => columns.first);
    final yColObj = columns.firstWhere((c) => c.field == _yColumnField, orElse: () => columns.first);

    // Prepare Data
    final currentRows = stateManager?.rows ?? rows;
    
    // Group values by X axis
    final Map<String, double> aggregatedData = {};
    for (var r in currentRows) {
      final xVal = r.cells[xColObj.field]?.value.toString().trim() ?? 'İsimsiz';
      final String xKey = xVal.isEmpty ? 'İsimsiz' : xVal;
      
      final yValStr = r.cells[yColObj.field]?.value.toString() ?? '0';
      double yVal = double.tryParse(yValStr) ?? 0.0;
      
      aggregatedData[xKey] = (aggregatedData[xKey] ?? 0) + yVal;
    }

    final dataEntries = aggregatedData.entries.toList();
    // Sort logic optional, let's keep it in order of appearance
    
    Widget chartWidget = const Center(child: Text('Grafik çizilemedi.'));
    
    if (dataEntries.isNotEmpty) {
      final maxY = dataEntries.map((e) => e.value).fold(0.0, (a, b) => a > b ? a : b);
      
      if (_chartType == 'pie') {
        final List<Color> colors = [Colors.blue, Colors.red, Colors.green, Colors.orange, Colors.purple, Colors.cyan, Colors.amber];
        int colorIdx = 0;
        chartWidget = PieChart(
          PieChartData(
            sections: dataEntries.map((e) {
              final color = colors[colorIdx % colors.length];
              colorIdx++;
              return PieChartSectionData(
                color: color,
                value: e.value,
                title: '${e.key}\\n${e.value}',
                radius: 120,
                titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
              );
            }).toList(),
            centerSpaceRadius: 40,
            sectionsSpace: 2,
          ),
        );
      } else if (_chartType == 'bar') {
        chartWidget = BarChart(
          BarChartData(
            alignment: BarChartAlignment.spaceAround,
            maxY: maxY * 1.2,
            barTouchData: BarTouchData(enabled: true),
            titlesData: FlTitlesData(
              show: true,
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 40,
                  getTitlesWidget: (value, meta) {
                    if (value.toInt() >= 0 && value.toInt() < dataEntries.length) {
                      return Padding(
                        padding: const EdgeInsets.only(top: 8.0),
                        child: Text(dataEntries[value.toInt()].key, style: const TextStyle(fontSize: 10)),
                      );
                    }
                    return const SizedBox();
                  },
                ),
              ),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(showTitles: true, reservedSize: 40),
              ),
              topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            ),
            borderData: FlBorderData(show: false),
            barGroups: dataEntries.asMap().entries.map((entry) {
              return BarChartGroupData(
                x: entry.key,
                barRods: [
                  BarChartRodData(
                    toY: entry.value.value,
                    color: Colors.blueAccent,
                    width: 20,
                    borderRadius: BorderRadius.circular(4),
                  )
                ],
              );
            }).toList(),
          ),
        );
      } else if (_chartType == 'line') {
        chartWidget = LineChart(
          LineChartData(
            lineBarsData: [
              LineChartBarData(
                spots: dataEntries.asMap().entries.map((entry) {
                  return FlSpot(entry.key.toDouble(), entry.value.value);
                }).toList(),
                isCurved: true,
                color: Colors.deepOrange,
                barWidth: 4,
                dotData: FlDotData(show: true),
              ),
            ],
            minY: 0,
            maxY: maxY * 1.2,
            titlesData: FlTitlesData(
              show: true,
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 40,
                  getTitlesWidget: (value, meta) {
                    if (value.toInt() >= 0 && value.toInt() < dataEntries.length) {
                      return Padding(
                        padding: const EdgeInsets.only(top: 8.0),
                        child: Text(dataEntries[value.toInt()].key, style: const TextStyle(fontSize: 10)),
                      );
                    }
                    return const SizedBox();
                  },
                ),
              ),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(showTitles: true, reservedSize: 40),
              ),
              topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            ),
            borderData: FlBorderData(show: true, border: Border.all(color: Colors.grey.shade300)),
          ),
        );
      }
    }

    return Column(
      children: [
        // Chart Controls
        Container(
          padding: const EdgeInsets.all(16),
          color: Theme.of(context).colorScheme.surface,
          child: Wrap(
            spacing: 16,
            runSpacing: 16,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              // X Axis
              DropdownButton<String>(
                value: _xColumnField,
                hint: const Text('X Ekseni (Kategori)'),
                items: columns.map((c) => DropdownMenuItem(value: c.field, child: Text('X: ${c.title}'))).toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _xColumnField = v);
                },
              ),
              // Y Axis
              DropdownButton<String>(
                value: _yColumnField,
                hint: const Text('Y Ekseni (Değer)'),
                items: columns.where((c) => c.type.isNumber).map((c) => DropdownMenuItem(value: c.field, child: Text('Y: ${c.title}'))).toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _yColumnField = v);
                },
              ),
              // Chart Type
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'bar', icon: Icon(Icons.bar_chart), label: Text('Çubuk')),
                  ButtonSegment(value: 'pie', icon: Icon(Icons.pie_chart), label: Text('Pasta')),
                  ButtonSegment(value: 'line', icon: Icon(Icons.show_chart), label: Text('Çizgi')),
                ],
                selected: {_chartType},
                onSelectionChanged: (v) {
                  setState(() => _chartType = v.first);
                },
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        // Chart Render Area
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(32.0),
            child: chartWidget,
          ),
        ),
      ],
    );
  }
"""

if "_buildChartView" not in content:
    content = content.replace("  // KANBAN VIEW", chart_view_code + "\n  // KANBAN VIEW")

with open(file_path, 'w') as f:
    f.write(content)

