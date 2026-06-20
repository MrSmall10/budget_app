import 'package:intl/intl.dart';

class Transaction {
  int? id;
  String title;
  double amount;
  String category;
  String type; // 'income' or 'expense'
  DateTime date;

  Transaction({
    this.id,
    required this.title,
    required this.amount,
    required this.category,
    required this.type,
    required this.date,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'amount': amount,
      'category': category,
      'type': type,
      'date': date.toIso8601String(),
    };
  }

  factory Transaction.fromMap(Map<String, dynamic> map) {
    return Transaction(
      id: map['id'],
      title: map['title'],
      amount: map['amount'],
      category: map['category'],
      type: map['type'],
      date: DateTime.parse(map['date']),
    );
  }

  String get formattedDate => DateFormat('dd MMM yyyy').format(date);
}