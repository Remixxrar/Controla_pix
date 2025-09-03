// lib/transaction_model.dart
class TransactionModel {
  final String pessoa;
  final double valor; // positivo = recebido, negativo = gasto
  final String banco;
  final String descricao;
  final String dataIso; // ISO string

  TransactionModel({
    required this.pessoa,
    required this.valor,
    required this.banco,
    required this.descricao,
    required this.dataIso,
  });

  Map<String, dynamic> toMap() {
    return {
      'pessoa': pessoa,
      'valor': valor,
      'banco': banco,
      'descricao': descricao,
      'data': dataIso,
    };
  }

  factory TransactionModel.fromMap(Map<String, dynamic> m) {
    return TransactionModel(
      pessoa: m['pessoa'] ?? '',
      valor: (m['valor'] is int)
          ? (m['valor'] as int).toDouble()
          : (m['valor'] as num).toDouble(),
      banco: m['banco'] ?? '',
      descricao: m['descricao'] ?? '',
      dataIso: m['data'] ?? '',
    );
  }
}
