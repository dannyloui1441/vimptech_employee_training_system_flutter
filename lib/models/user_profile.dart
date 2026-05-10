class UserProfile {
  final String id;
  final String email;
  final String name;
  final String department;
  final String role;
  final String? avatar;

  UserProfile({
    required this.id,
    required this.email,
    required this.name,
    required this.department,
    required this.role,
    this.avatar,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      department: json['department']?.toString() ?? '',
      role: json['role']?.toString() ?? 'Employee',
      avatar: json['avatar']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'name': name,
      'department': department,
      'role': role,
      'avatar': avatar,
    };
  }
}
