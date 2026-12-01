import 'service_item.dart';
import 'working_hour.dart';

/// Profissional na busca do cliente.
class ProfessionalSummary {
  const ProfessionalSummary({
    required this.id,
    required this.businessName,
    this.profession,
    this.address,
    this.minPrice,
  });

  final String id;
  final String businessName;
  final String? profession;
  final String? address;
  final double? minPrice;

  factory ProfessionalSummary.fromJson(Map<String, dynamic> json) => ProfessionalSummary(
    id: json['id'] as String,
    businessName: json['businessName'] as String,
    profession: json['profession'] as String?,
    address: json['address'] as String?,
    minPrice: (json['minPrice'] as num?)?.toDouble(),
  );
}

/// Página pública do profissional.
class ProfessionalPage {
  const ProfessionalPage({
    required this.id,
    required this.businessName,
    required this.phone,
    required this.workingHours,
    required this.services,
    this.profession,
    this.address,
    this.about,
  });

  final String id;
  final String businessName;
  final String phone;
  final String? profession;
  final String? address;
  final String? about;
  final List<WorkingHour> workingHours;
  final List<ServiceItem> services;

  factory ProfessionalPage.fromJson(Map<String, dynamic> json) => ProfessionalPage(
    id: json['id'] as String,
    businessName: json['businessName'] as String,
    phone: json['phone'] as String,
    profession: json['profession'] as String?,
    address: json['address'] as String?,
    about: json['about'] as String?,
    workingHours: (json['workingHours'] as List)
        .map((e) => WorkingHour.fromJson(e as Map<String, dynamic>))
        .toList(),
    services: (json['services'] as List).map((e) => ServiceItem.fromJson(e as Map<String, dynamic>)).toList(),
  );
}
