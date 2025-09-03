// lib/add_transaction_page.dart
import 'package:flutter/material.dart';
import 'transaction_model.dart';

class AddTransactionPage extends StatefulWidget {
  final List<String> bancos;
  const AddTransactionPage({super.key, required this.bancos});

  @override
  State<AddTransactionPage> createState() => _AddTransactionPageState();
}

class _AddTransactionPageState extends State<AddTransactionPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _pessoaCtrl = TextEditingController();
  final TextEditingController _valorCtrl = TextEditingController();
  final TextEditingController _descCtrl = TextEditingController();
  String? _banco;
  bool _isExpense = false;

  @override
  void initState() {
    super.initState();
    if (widget.bancos.isNotEmpty) _banco = widget.bancos.first;
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final raw = _valorCtrl.text.replaceAll(',', '.');
    double v = double.tryParse(raw) ?? 0.0;
    if (_isExpense && v > 0) v = -v;

    final tx = TransactionModel(
      pessoa: _pessoaCtrl.text.trim(),
      valor: v,
      banco: _banco ?? widget.bancos.first,
      descricao: _descCtrl.text.trim(),
      dataIso: DateTime.now().toIso8601String(),
    );

    Navigator.pop(context, tx.toMap()); // retorna mapa para a Home
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Novo Pix')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _pessoaCtrl,
                decoration: const InputDecoration(labelText: 'Pessoa'),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Informe a pessoa' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _valorCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                    labelText: 'Valor (use - para despesa ou marque abaixo)'),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Informe o valor' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _banco,
                items: widget.bancos
                    .map((b) => DropdownMenuItem(value: b, child: Text(b)))
                    .toList(),
                onChanged: (v) => setState(() => _banco = v),
                decoration: const InputDecoration(labelText: 'Banco'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descCtrl,
                decoration: const InputDecoration(labelText: 'Descrição'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Text('Tipo:'),
                  const SizedBox(width: 12),
                  ChoiceChip(
                    label: const Text('Receita'),
                    selected: !_isExpense,
                    onSelected: (s) => setState(() => _isExpense = !s),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Despesa'),
                    selected: _isExpense,
                    onSelected: (s) => setState(() => _isExpense = s),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                  onPressed: _submit, child: const Text('Salvar Pix')),
            ],
          ),
        ),
      ),
    );
  }
}
