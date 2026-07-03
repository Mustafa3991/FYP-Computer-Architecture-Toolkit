class User {
  final int userId;
  final String email;
  final String role;

  User({
    required this.userId,
    required this.email,
    required this.role,
  });

  // Maps the inner 'user' object from C#
  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      userId: json['UserID'] ?? 0,
      email: json['Email'] ?? '',
      role: json['Role'] ?? 'User',
    );
  }

  // Helper to handle the wrapped response: { "message": "...", "user": {...} }
  factory User.fromLoginResponse(Map<String, dynamic> json) {
    return User.fromJson(json['user']);
  }
}