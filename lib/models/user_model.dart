class UserModel {
  final String id;
  final String? email;
  final String? name;
  final bool isGuest;

  UserModel({
    required this.id,
    this.email,
    this.name,
    this.isGuest = false,
  });

  factory UserModel.guest() {
    return UserModel(
      id: 'guest_${DateTime.now().millisecondsSinceEpoch}',
      isGuest: true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'name': name,
      'isGuest': isGuest,
    };
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String,
      email: json['email'] as String?,
      name: json['name'] as String?,
      isGuest: json['isGuest'] as bool? ?? false,
    );
  }
}







