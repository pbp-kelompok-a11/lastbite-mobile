enum OrderStatus {
  pending('pending', 'Pending'),
  ready('ready_to_pickup', 'Ready to Pickup'),
  completed('completed', 'Completed'),
  cancelled('cancelled', 'Dibatalkan');

  const OrderStatus(this.value, this.label);

  final String value;
  final String label;

  bool get isActive => this == pending || this == ready;
}

enum OrderAction {
  cancel('Batalkan pesanan'),
  ready('Tandai siap diambil'),
  complete('Verifikasi pickup');

  const OrderAction(this.label);

  final String label;
}

class Order {
  const Order({
    required this.id,
    required this.foodName,
    required this.customerName,
    required this.merchantName,
    required this.storeId,
    required this.quantity,
    required this.totalPrice,
    required this.status,
    required this.pickupDate,
    required this.pickupStart,
    required this.pickupEnd,
  });

  factory Order.fromJson(Map<String, dynamic> json) {
    return Order(
      id: json['id'] as String,
      foodName: json['food_name'] as String,
      customerName: json['customer_name'] as String? ?? '',
      merchantName: json['merchant_name'] as String? ?? '',
      storeId: json['store_id'] as int?,
      quantity: json['quantity'] as int,
      totalPrice: num.parse(json['total_price'].toString()),
      status: OrderStatus.values.firstWhere(
        (status) => status.value == json['status'],
      ),
      pickupDate: DateTime.parse(json['pickup_date'] as String),
      pickupStart: json['pickup_start'] as String,
      pickupEnd: json['pickup_end'] as String,
    );
  }

  final String id;
  final String foodName;
  final String customerName;
  final String merchantName;
  final int? storeId;
  final int quantity;
  final num totalPrice;
  final OrderStatus status;
  final DateTime pickupDate;
  final String pickupStart;
  final String pickupEnd;
}

class ReservableBag {
  const ReservableBag({
    required this.id,
    required this.name,
    required this.merchantName,
    required this.imageUrl,
    required this.stock,
    required this.price,
    required this.pickupStart,
    required this.pickupEnd,
  });

  factory ReservableBag.fromJson(Map<String, dynamic> json) {
    return ReservableBag(
      id: json['id'] as String,
      name: json['name'] as String,
      merchantName: json['merchant_name'] as String? ?? '',
      imageUrl: json['image_src'] as String? ?? '',
      stock: json['stock'] as int,
      price: num.parse(json['discounted_price'].toString()),
      pickupStart: json['pickup_start'] as String,
      pickupEnd: json['pickup_end'] as String,
    );
  }

  final String id;
  final String name;
  final String merchantName;
  final String imageUrl;
  final int stock;
  final num price;
  final String pickupStart;
  final String pickupEnd;
}
