/// Serviço oferecido pelo profissional (corte, barba...).
class ServiceItem {
  const ServiceItem({
    required this.id,
    required this.name,
    required this.durationMinutes,
    required this.price,
    this.active = true,
  });

  final String id;
  final String name;
  final int durationMinutes;
  final double price;
  final bool active;

  factory ServiceItem.fromJson(Map<String, dynamic> json) => ServiceItem(
    id: json['id'] as String,
    name: json['name'] as String,
    durationMinutes: (json['durationMinutes'] as num).toInt(),
    price: (json['price'] as num).toDouble(),
    active: json['active'] as bool? ?? true,
  );
}
