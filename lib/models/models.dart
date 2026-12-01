class AccountModel {
  final String id;
  final String name;
  final String type; // صندوق، بنك، عميل، مورد
  final String currency;
  final int updatedAt;
  final int isSynced;
  final int isDeleted;

  AccountModel({
    required this.id,
    required this.name,
    required this.type,
    required this.currency,
    required this.updatedAt,
    this.isSynced = 0,
    this.isDeleted = 0,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'type': type,
        'currency': currency,
        'updated_at': updatedAt,
        'is_synced': isSynced,
        'is_deleted': isDeleted,
      };

  factory AccountModel.fromMap(Map<String, dynamic> map) => AccountModel(
        id: map['id'],
        name: map['name'],
        type: map['type'],
        currency: map['currency'] ?? 'YER',
        updatedAt: map['updated_at'],
        isSynced: map['is_synced'] ?? 0,
        isDeleted: map['is_deleted'] ?? 0,
      );
}

class CategoryModel {
  final String id;
  final String title;
  final String kind; // IN أو OUT
  final int updatedAt;
  final int isSynced;
  final int isDeleted;

  CategoryModel({
    required this.id,
    required this.title,
    required this.kind,
    required this.updatedAt,
    this.isSynced = 0,
    this.isDeleted = 0,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'kind': kind,
        'updated_at': updatedAt,
        'is_synced': isSynced,
        'is_deleted': isDeleted,
      };

  factory CategoryModel.fromMap(Map<String, dynamic> map) => CategoryModel(
        id: map['id'],
        title: map['title'],
        kind: map['kind'],
        updatedAt: map['updated_at'],
        isSynced: map['is_synced'] ?? 0,
        isDeleted: map['is_deleted'] ?? 0,
      );
}

class TransactionModel {
  final String id;
  final String accountId;
  final String categoryId;
  final double amount;
  final String type; // IN (له/دخل) أو OUT (عليه/مصروف)
  final String note;
  final int transactionDate;
  final int updatedAt;
  final int isSynced;
  final int isDeleted;

  TransactionModel({
    required this.id,
    required this.accountId,
    required this.categoryId,
    required this.amount,
    required this.type,
    required this.note,
    required this.transactionDate,
    required this.updatedAt,
    this.isSynced = 0,
    this.isDeleted = 0,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'account_id': accountId,
        'category_id': categoryId,
        'amount': amount,
        'type': type,
        'note': note,
        'transaction_date': transactionDate,
        'updated_at': updatedAt,
        'is_synced': isSynced,
        'is_deleted': isDeleted,
      };

  factory TransactionModel.fromMap(Map<String, dynamic> map) => TransactionModel(
        id: map['id'],
        accountId: map['account_id'],
        categoryId: map['category_id'],
        amount: (map['amount'] as num).toDouble(),
        type: map['type'],
        note: map['note'] ?? '',
        transactionDate: map['transaction_date'],
        updatedAt: map['updated_at'],
        isSynced: map['is_synced'] ?? 0,
        isDeleted: map['is_deleted'] ?? 0,
      );
}
