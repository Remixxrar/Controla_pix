// lib/history_page.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:io';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:cross_file/cross_file.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  List<Map<String, dynamic>> all = [];
  List<Map<String, dynamic>> filtered = [];

  // filtros
  DateTimeRange? dateRange;
  String? pessoaFilter;
  String? bancoFilter;
  double? minValue;
  double? maxValue;

  final df = DateFormat('yyyy-MM-dd HH:mm');

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final s = prefs.getString('transactions');
    if (s != null) {
      final List dec = jsonDecode(s);
      all = dec.map((e) => Map<String, dynamic>.from(e)).toList();
    } else {
      all = [];
    }
    _apply();
  }

  void _apply() {
    var list = all;
    if (dateRange != null) {
      list = list.where((t) {
        final d = DateTime.parse(t['data']);
        return !d.isBefore(dateRange!.start) && !d.isAfter(dateRange!.end);
      }).toList();
    }
    if (pessoaFilter != null && pessoaFilter!.isNotEmpty) {
      list = list
          .where((t) => t['pessoa']
              .toString()
              .toLowerCase()
              .contains(pessoaFilter!.toLowerCase()))
          .toList();
    }
    if (bancoFilter != null && bancoFilter!.isNotEmpty) {
      list = list.where((t) => t['banco'] == bancoFilter).toList();
    }
    if (minValue != null)
      list = list
          .where((t) => (t['valor'] as num).toDouble() >= minValue!)
          .toList();
    if (maxValue != null)
      list = list
          .where((t) => (t['valor'] as num).toDouble() <= maxValue!)
          .toList();

    setState(() => filtered = list);
  }

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 1),
      initialDateRange: dateRange ??
          DateTimeRange(
              start: now.subtract(const Duration(days: 30)), end: now),
    );
    if (picked != null) {
      dateRange = picked;
      _apply();
    }
  }

  Future<void> _exportCsv() async {
    if (filtered.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Nenhum dado para exportar')));
      return;
    }

    final sb = StringBuffer();
    sb.writeln('data,pessoa,banco,valor,descricao');
    for (var t in filtered) {
      final d = DateTime.parse(t['data']);
      final line =
          '"${DateFormat('yyyy-MM-dd HH:mm').format(d)}","${t['pessoa']}","${t['banco']}",${t['valor']},"${t['descricao']}"';
      sb.writeln(line);
    }

    // Criar arquivo temporário
    final directory = await getTemporaryDirectory();
    final path =
        '${directory.path}/ControlaPix_${DateTime.now().millisecondsSinceEpoch}.csv';
    final file = File(path);
    await file.writeAsString(sb.toString());

    // Compartilhar o arquivo CSV
    await Share.shareXFiles([XFile(file.path)], text: 'Exportação ControlaPix');
  }

  Future<void> _deleteItem(int indexFiltered) async {
    final item = filtered[indexFiltered];
    final indexAll = all.indexWhere((e) =>
        e['data'] == item['data'] &&
        e['pessoa'] == item['pessoa'] &&
        (e['valor'] == item['valor']));
    if (indexAll >= 0) {
      all.removeAt(indexAll);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('transactions', jsonEncode(all));
      await _load();
    }
  }

  void _showFilterDialog() {
    final pessoaCtrl = TextEditingController(text: pessoaFilter ?? '');
    final minCtrl = TextEditingController(text: minValue?.toString() ?? '');
    final maxCtrl = TextEditingController(text: maxValue?.toString() ?? '');
    String? bankLocal = bancoFilter;

    final banks = all
        .map((e) => e['banco']?.toString() ?? '')
        .toSet()
        .where((s) => s.isNotEmpty)
        .toList();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Filtros'),
        content: SingleChildScrollView(
          child: Column(
            children: [
              TextField(
                  controller: pessoaCtrl,
                  decoration: const InputDecoration(labelText: 'Pessoa')),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: bankLocal,
                items: [null, ...banks]
                    .map((b) =>
                        DropdownMenuItem(value: b, child: Text(b ?? 'Todos')))
                    .toList(),
                onChanged: (v) => bankLocal = v,
                decoration: const InputDecoration(labelText: 'Banco'),
              ),
              const SizedBox(height: 8),
              TextField(
                  controller: minCtrl,
                  decoration: const InputDecoration(labelText: 'Valor mínimo'),
                  keyboardType: TextInputType.number),
              const SizedBox(height: 8),
              TextField(
                  controller: maxCtrl,
                  decoration: const InputDecoration(labelText: 'Valor máximo'),
                  keyboardType: TextInputType.number),
              const SizedBox(height: 8),
              ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    await _pickDateRange();
                  },
                  child: const Text('Selecionar período (opcional)')),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () {
                pessoaFilter = null;
                bancoFilter = null;
                minValue = null;
                maxValue = null;
                dateRange = null;
                _apply();
                Navigator.pop(ctx);
              },
              child: const Text('Limpar')),
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar')),
          ElevatedButton(
              onPressed: () {
                pessoaFilter =
                    pessoaCtrl.text.isNotEmpty ? pessoaCtrl.text : null;
                bancoFilter = bankLocal;
                minValue = minCtrl.text.isNotEmpty
                    ? double.tryParse(minCtrl.text)
                    : null;
                maxValue = maxCtrl.text.isNotEmpty
                    ? double.tryParse(maxCtrl.text)
                    : null;
                _apply();
                Navigator.pop(ctx);
              },
              child: const Text('Aplicar')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Histórico'),
        actions: [
          IconButton(
              icon: const Icon(Icons.filter_list),
              onPressed: _showFilterDialog),
          IconButton(
              icon: const Icon(Icons.file_download), onPressed: _exportCsv),
        ],
      ),
      body: filtered.isEmpty
          ? const Center(child: Text('Nenhuma transação'))
          : ListView.builder(
              itemCount: filtered.length,
              itemBuilder: (ctx, i) {
                final t = filtered[i];
                final d = DateTime.parse(t['data']);
                return Card(
                  margin:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  child: ListTile(
                    title: Text('${t['pessoa']} — ${t['banco']}'),
                    subtitle: Text('${t['descricao']}\n${df.format(d)}'),
                    isThreeLine: true,
                    trailing: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$')
                              .format((t['valor'] as num).toDouble()),
                          style: TextStyle(
                              color: (t['valor'] as num).toDouble() >= 0
                                  ? Colors.green
                                  : Colors.red),
                        ),
                        TextButton(
                          onPressed: () => _deleteItem(i),
                          child: const Text(
                            'X',
                            style: TextStyle(
                              color: Colors.red,
                              fontSize: 20,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
