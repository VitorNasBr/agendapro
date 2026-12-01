enum UserRole { professional, client }

UserRole parseRole(String value) => value == 'PROFESSIONAL' ? UserRole.professional : UserRole.client;

String roleToApi(UserRole role) => role == UserRole.professional ? 'PROFESSIONAL' : 'CLIENT';

class AppUser {
  const AppUser({
    required this.id,
    required this.role,
    required this.name,
    required this.email,
    required this.phone,
    this.businessName,
    this.profession,
    this.address,
    this.about,
    this.slug,
    this.listed = true,
  });

  final String id;
  final UserRole role;
  final String name;
  final String email;
  final String phone;
  final String? businessName;
  final String? profession;
  final String? address;
  final String? about;
  final String? slug;
  final bool listed;

  bool get isProfessional => role == UserRole.professional;

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
    id: json['id'] as String,
    role: parseRole(json['role'] as String),
    name: json['name'] as String,
    email: json['email'] as String,
    phone: json['phone'] as String,
    businessName: json['businessName'] as String?,
    profession: json['profession'] as String?,
    address: json['address'] as String?,
    about: json['about'] as String?,
    slug: json['slug'] as String?,
    listed: json['listed'] as bool? ?? true,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'role': roleToApi(role),
    'name': name,
    'email': email,
    'phone': phone,
    'businessName': businessName,
    'profession': profession,
    'address': address,
    'about': about,
    'slug': slug,
    'listed': listed,
  };
}
