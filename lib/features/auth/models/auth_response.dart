class AuthResponse {
  final String accessToken;
  final String? refreshToken;
  final DateTime? expiresAt;
  final String userId;
  final String email;
  final String fullName;

  const AuthResponse({
    required this.accessToken,
    this.refreshToken,
    this.expiresAt,
    required this.userId,
    required this.email,
    required this.fullName,
  });

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    final token = (json['accessToken'] ?? json['token'] ?? '').toString();
    return AuthResponse(
      accessToken: token,
      refreshToken: json['refreshToken']?.toString(),
      expiresAt: json['expiresAt'] != null
          ? DateTime.tryParse(json['expiresAt'].toString())
          : null,
      userId: (json['userId'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      fullName: (json['fullName'] ?? '').toString(),
    );
  }
}
