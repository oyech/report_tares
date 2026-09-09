class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.areaKerja,
    required this.role,
  });

  final String id;
  final String name;
  final String areaKerja;
  final String role;

  bool get canViewAllReports => role == 'admin' || role == 'spv';

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
        id: json['id']?.toString() ?? '',
        name: json['display_name']?.toString() ?? '',
        areaKerja: json['area_kerja']?.toString() ?? '',
        role: json['role']?.toString() ?? 'user',
      );
}
