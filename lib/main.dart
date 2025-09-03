// lib/main.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';

import 'transaction_model.dart';
import 'add_transaction_page.dart';
import 'history_page.dart';

void main() {
  runApp(const ControlaPixApp());
}

class ControlaPixApp extends StatelessWidget {
  const ControlaPixApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Controla Pix',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primaryColor: const Color.fromRGBO(246, 239, 210, 1)),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Map<String, dynamic>> transactions = [];
  final List<String> bancos = [
    'Santander',
    'Banco do Brasil',
    'Sicob - PF',
    'Sicob - PJ'
  ];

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
      transactions = dec.map((e) => Map<String, dynamic>.from(e)).toList();
    } else {
      // seed exemplo para primeira execução
      transactions = [
        {
          'pessoa': 'Salário',
          'valor': 3000.0,
          'banco': 'Sicob - PF',
          'descricao': 'Salário mensal',
          'data': DateTime.now().toIso8601String(),
        },
        {
          'pessoa': 'Supermercado',
          'valor': -250.0,
          'banco': 'Banco do Brasil',
          'descricao': 'Compras',
          'data': DateTime.now()
              .subtract(const Duration(days: 2))
              .toIso8601String(),
        },
      ];
      await prefs.setString('transactions', jsonEncode(transactions));
    }
    setState(() {});
  }

  Future<void> _saveAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('transactions', jsonEncode(transactions));
  }

  double get totalReceitas => transactions
      .where((t) => (t['valor'] as num).toDouble() > 0)
      .fold(0.0, (s, t) => s + (t['valor'] as num).toDouble().abs());
  double get totalGastos => transactions
      .where((t) => (t['valor'] as num).toDouble() < 0)
      .fold(0.0, (s, t) => s + (t['valor'] as num).toDouble().abs());

  String fmt(double v) =>
      NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$').format(v);

  Future<void> _openAdd() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AddTransactionPage(bancos: bancos)),
    );
    // result é um mapa retornado no submit
    if (result != null && result is Map<String, dynamic>) {
      // evitar duplicidade: checar se já existe um item com mesma data/pessoa/valor
      final exists = transactions.any((t) =>
          t['data'] == result['data'] &&
          t['pessoa'] == result['pessoa'] &&
          (t['valor'] == result['valor']));
      if (!exists) {
        transactions.insert(0, result);
        await _saveAll();
        setState(() {});
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final last = transactions.take(5).toList();
    final chartSections = <PieChartSectionData>[];
    final recibos = totalReceitas;
    final gastos = totalGastos;
    if (recibos + gastos == 0) {
      chartSections
          .add(PieChartSectionData(value: 1, title: '—', color: Colors.grey));
    } else {
      if (recibos > 0)
        chartSections.add(PieChartSectionData(
            value: recibos,
            title: 'Recebidos',
            color: const Color.fromARGB(255, 153, 175, 154)));
      if (gastos > 0)
        chartSections.add(PieChartSectionData(
            value: gastos,
            title: 'Gastos',
            color: const Color.fromARGB(255, 218, 114, 107)));
    }

    return Scaffold(
      backgroundColor: const Color.fromRGBO(246, 239, 210, 1),
      appBar: AppBar(
        backgroundColor: const Color.fromRGBO(246, 239, 210, 1),
        elevation: 0,
        title: const Text('CONTROLA PIX',
            style: TextStyle(
                color: Color.fromRGBO(228, 54, 54, 1),
                fontSize: 36,
                fontFamily: 'Georgia Bold')),
        centerTitle: true,
        actions: [
          IconButton(
              icon: const Icon(Icons.history, color: Colors.black),
              onPressed: () async {
                await Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const HistoryPage()));
                _load();
              }),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
        child: Column(
          children: [
            Text(
              'GASTOS: ${fmt(totalGastos)}',
              style: TextStyle(
                fontSize: 24,
                color: const Color.fromARGB(255, 218, 114, 107),
                fontWeight: FontWeight.bold,
                fontFamily: 'Arial',
              ),
            ),
            Text(
              'RECEBIDOS: ${fmt(totalReceitas)}',
              style: TextStyle(
                fontSize: 24,
                color: const Color.fromARGB(255, 153, 175, 154),
                fontWeight: FontWeight.bold,
                fontFamily: 'Arial',
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 200, // altura do gráfico
              child: PieChart(
                PieChartData(
                  sections: chartSections,
                  centerSpaceRadius: 40, // espaço no meio
                  sectionsSpace: 2,
                  borderData: FlBorderData(show: false),
                ),
              ),
            ),
            ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: const Color.fromRGBO(228, 54, 54, 1),
                    foregroundColor: const Color.fromARGB(255, 255, 255, 255)),
                onPressed: _openAdd,
                child: const Text('NOVO PIX')),
            const SizedBox(height: 12),
            const Text('ULTIMOS GASTOS',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Expanded(
              child: SingleChildScrollView(
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('DATA')),
                    DataColumn(label: Text('PESSOA')),
                    DataColumn(label: Text('BANCO')),
                    DataColumn(label: Text('VALOR')),
                  ],
                  rows: last.map((t) {
                    final d = DateTime.parse(t['data']);
                    return DataRow(cells: [
                      DataCell(Text(DateFormat('yyyy-MM-dd').format(d))),
                      DataCell(Text(t['pessoa'])),
                      DataCell(Text(t['banco'])),
                      DataCell(Text(fmt((t['valor'] as num).toDouble()))),
                    ]);
                  }).toList(),
                ),
              ),
            ),
            Align(
                alignment: Alignment.bottomRight,
                child: IconButton(
                    icon: const Icon(Icons.arrow_forward),
                    onPressed: () async {
                      await Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const HistoryPage()));
                      _load();
                    })),
          ],
        ),
      ),
    );
  }
}
