enum TransactionType { buy, sell }

class TransactionModel {
  final int? id;
  final int userId;
  final String symbol;
  final String stockName;
  final TransactionType type;
  final int quantity;
  final double price;
  final double totalAmount;
  final DateTime timestamp;

  TransactionModel({
    this.id,
    required this.userId,
    required this.symbol,
    required this.stockName,
    required this.type,
    required this.quantity,
    required this.price,
    DateTime? timestamp,
  })  : totalAmount = price * quantity,
        timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'symbol': symbol,
      'stock_name': stockName,
      'type': type.name,
      'quantity': quantity,
      'price': price,
      'total_amount': totalAmount,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory TransactionModel.fromMap(Map<String, dynamic> map) {
    return TransactionModel(
      id: map['id'] as int?,
      userId: map['user_id'] as int,
      symbol: map['symbol'] as String,
      stockName: map['stock_name'] as String,
      type: TransactionType.values.firstWhere(
        (t) => t.name == map['type'],
      ),
      quantity: map['quantity'] as int,
      price: (map['price'] as num).toDouble(),
      timestamp: DateTime.parse(map['timestamp'] as String),
    );
  }
}
