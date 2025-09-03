import 'transaction_model.dart';

class BankModel {
  final List<TransactionModel> transactions = [];

  void addTransaction(TransactionModel transaction) {
    transactions.add(transaction);
  }

  void removeTransaction(int index) {
    transactions.removeAt(index);
  }

  double get saldo {
    return transactions.fold(0, (total, t) => total + t.valor);
  }
}
