import 'package:flutter/material.dart';
import '../models/transaction.dart';
import '../services/database_helper.dart';

class TransactionProvider extends ChangeNotifier {
  List<Transaction> _transactions = [];
  bool _isLoading = true;
  String? _error;

  final DatabaseHelper _dbHelper = DatabaseHelper();

  List<Transaction> get transactions => _transactions;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // --- Геттеры для статистики (безопасные) ---

  double get totalIncome {
    return _transactions
        .where((t) => t.type == 'income')
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  double get totalExpense {
    return _transactions
        .where((t) => t.type == 'expense')
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  double get balance => totalIncome - totalExpense;

  Map<String, double> get expensesByCategory {
    Map<String, double> map = {};
    for (var t in _transactions.where((t) => t.type == 'expense')) {
      map[t.category] = (map[t.category] ?? 0) + t.amount;
    }
    return map;
  }

  // --- Загрузка данных с обработкой ошибок ---

  Future<void> loadTransactions() async {
    _isLoading = true;
    _error = null;
    try {
      _transactions = await _dbHelper.getAllTransactions();
    } catch (e) {
      _error = e.toString();
      _transactions = [];
      print('Ошибка загрузки транзакций: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // --- Добавление транзакции ---

  Future<void> addTransaction(Transaction transaction) async {
    try {
      int id = await _dbHelper.insertTransaction(transaction);
      transaction.id = id;
      _transactions.insert(0, transaction);
      notifyListeners();
    } catch (e) {
      print('Ошибка добавления: $e');
      // Можно показать пользователю SnackBar
    }
  }

  // --- Удаление ---

  Future<void> deleteTransaction(int id) async {
    try {
      await _dbHelper.deleteTransaction(id);
      _transactions.removeWhere((t) => t.id == id);
      notifyListeners();
    } catch (e) {
      print('Ошибка удаления: $e');
    }
  }

  Future<void> deleteAllTransactions() async {
    try {
      await _dbHelper.deleteAllTransactions();
      _transactions.clear();
      notifyListeners();
    } catch (e) {
      print('Ошибка удаления всех: $e');
    }
  }
}