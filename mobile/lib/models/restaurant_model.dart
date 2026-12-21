class RestaurantModel {
  final String id;
  final String name;
  final String description;
  final String address;
  final String category;
  final int? priceRange;
  final bool hasLocation;
  final double latitude;
  final double longitude;
  final double ratingAverage;
  final int reviewsCount;
  final int viewsCount;
  final int favoritesCount;
  final String imageUrl;
  final String phone;
  final String ownerId;
  final List<String> adminIds;
  final String status;
  final bool isFavorite;

  const RestaurantModel({
    required this.id,
    required this.name,
    required this.description,
    required this.address,
    required this.category,
    this.priceRange,
    this.hasLocation = true,
    required this.latitude,
    required this.longitude,
    required this.ratingAverage,
    required this.reviewsCount,
    this.viewsCount = 0,
    this.favoritesCount = 0,
    required this.imageUrl,
    this.phone = '',
    this.ownerId = '',
    this.adminIds = const [],
    this.status = 'pendiente',
    this.isFavorite = false,
  });

  factory RestaurantModel.fromJson(Map<String, dynamic> json) {
    String st = ((json['status'] ?? json['estado']) as String? ?? 'pendiente').toLowerCase();
    if (st == 'pending') st = 'pendiente';
    if (st == 'active') st = 'activo';

    final rawAdmins = (json['adminIds'] ?? json['admin_ids']) as List<dynamic>?;
    final List<String> admins = rawAdmins != null ? rawAdmins.map((e) => e.toString()).toList() : [];

    final lat=json['latitude'] ?? json['latitud'];
    final lng=json['longitude'] ?? json['longitud'];
    final located=lat is num && lng is num && lat.isFinite && lng.isFinite &&
        lat.abs()<=90 && lng.abs()<=180 && json['hasLocation']!=false;
    return RestaurantModel(
      id: json['id'] as String? ?? '',
      name: (json['name'] ?? json['nombre']) as String? ?? '',
      description: (json['description'] ?? json['descripcion']) as String? ?? '',
      address: (json['address'] ?? json['direccion']) as String? ?? '',
      category: (json['category'] ?? json['categoria']) as String? ?? 'Gastronomía',
      priceRange: ((json['priceRange'] ?? json['rango_precio']) as num?)?.toInt(),
      hasLocation: located,
      latitude: located ? lat.toDouble() : 0,
      longitude: located ? lng.toDouble() : 0,
      ratingAverage: ((json['ratingAverage'] ?? json['rating_promedio']) as num?)?.toDouble() ?? 0.0,
      reviewsCount: ((json['reviewsCount'] ?? json['total_resenas']) as num?)?.toInt() ?? 0,
      viewsCount: ((json['viewsCount'] ?? json['visitas_perfil']) as num?)?.toInt() ?? 0,
      favoritesCount: ((json['favoritesCount'] ?? json['total_likes']) as num?)?.toInt() ?? 0,
      imageUrl: (json['imageUrl'] ?? json['url'] ?? json['image_url']) as String? ??
          '',
      phone: (json['phone'] ?? json['telefono']) as String? ?? '',
      ownerId: (json['ownerId'] ?? json['owner_id']) as String? ?? '',
      adminIds: admins,
      status: st,
      isFavorite: (json['isFavorite'] ?? json['is_favorite']) as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'description': description,
        'address': address,
        'category': category,
        'priceRange': priceRange, 'hasLocation':hasLocation,
      'latitude': hasLocation ? latitude : null,
        'longitude': hasLocation ? longitude : null,
        'ratingAverage': ratingAverage,
        'reviewsCount': reviewsCount,
        'viewsCount': viewsCount,
        'favoritesCount': favoritesCount,
        'imageUrl': imageUrl,
        'phone': phone,
        'ownerId': ownerId,
        'adminIds': adminIds,
        'status': status,
      };
}
