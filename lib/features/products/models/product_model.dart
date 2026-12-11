enum SyncStatus {
  synced,
  pendingCreate,
  pendingUpdate,
  pendingDelete;

  static SyncStatus fromName(String? value) {
    return SyncStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => SyncStatus.synced,
    );
  }
}

class ProductModel {
  final int id;
  final String name;
  final String? description;
  final double price;
  final int quantity;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final SyncStatus syncStatus;

  const ProductModel({
    required this.id,
    required this.name,
    this.description,
    required this.price,
    required this.quantity,
    this.createdAt,
    this.updatedAt,
    this.syncStatus = SyncStatus.synced,
  });

  bool get isSynced => syncStatus == SyncStatus.synced;
  bool get isPending => syncStatus != SyncStatus.synced;

  ProductModel copyWith({
    int? id,
    String? name,
    String? description,
    bool clearDescription = false,
    double? price,
    int? quantity,
    DateTime? createdAt,
    DateTime? updatedAt,
    SyncStatus? syncStatus,
  }) {
    return ProductModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: clearDescription ? null : (description ?? this.description),
      price: price ?? this.price,
      quantity: quantity ?? this.quantity,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    return ProductModel(
      id: (json['id'] as num).toInt(),
      name: (json['name'] ?? '').toString(),
      description: json['description']?.toString(),
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'].toString())
          : null,
      syncStatus: SyncStatus.synced,
    );
  }

  factory ProductModel.fromMap(Map<dynamic, dynamic> map) {
    return ProductModel(
      id: (map['id'] as num).toInt(),
      name: (map['name'] ?? '').toString(),
      description: map['description']?.toString(),
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      quantity: (map['quantity'] as num?)?.toInt() ?? 0,
      createdAt: map['createdAt'] != null
          ? DateTime.tryParse(map['createdAt'].toString())
          : null,
      updatedAt: map['updatedAt'] != null
          ? DateTime.tryParse(map['updatedAt'].toString())
          : null,
      syncStatus: SyncStatus.fromName(map['syncStatus']?.toString()),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'price': price,
      'quantity': quantity,
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'syncStatus': syncStatus.name,
    };
  }

  Map<String, dynamic> toPayload() {
    return {
      'name': name.trim(),
      'description':
          description?.trim().isEmpty == true ? null : description?.trim(),
      'price': price,
      'quantity': quantity,
    };
  }
}
