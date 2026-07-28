class UserProfile {
  const UserProfile({
    required this.displayName,
    this.email,
    this.phone,
    this.bio,
    this.avatarPath,
    required this.createdAt,
  });

  final String displayName;
  final String? email;
  final String? phone;
  final String? bio;
  final String? avatarPath;
  final DateTime createdAt;

  bool get hasAvatar =>
      avatarPath != null && avatarPath!.trim().isNotEmpty;

  bool get isSetup => displayName.trim().isNotEmpty;

  String get firstName {
    final parts = displayName.trim().split(RegExp(r'\s+'));
    return parts.isEmpty ? '' : parts.first;
  }

  String get initials {
    final parts = displayName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'MS';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  String get subtitle {
    if (email != null && email!.trim().isNotEmpty) return email!.trim();
    if (phone != null && phone!.trim().isNotEmpty) return phone!.trim();
    return 'Complete your profile';
  }

  UserProfile copyWith({
    String? displayName,
    String? email,
    String? phone,
    String? bio,
    String? avatarPath,
    DateTime? createdAt,
    bool clearEmail = false,
    bool clearPhone = false,
    bool clearBio = false,
    bool clearAvatar = false,
  }) {
    return UserProfile(
      displayName: displayName ?? this.displayName,
      email: clearEmail ? null : (email ?? this.email),
      phone: clearPhone ? null : (phone ?? this.phone),
      bio: clearBio ? null : (bio ?? this.bio),
      avatarPath: clearAvatar ? null : (avatarPath ?? this.avatarPath),
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'displayName': displayName,
        'email': email,
        'phone': phone,
        'bio': bio,
        'avatarPath': avatarPath,
        'createdAt': createdAt.toIso8601String(),
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      displayName: json['displayName'] as String? ?? '',
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      bio: json['bio'] as String?,
      avatarPath: json['avatarPath'] as String?,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  factory UserProfile.empty() => UserProfile(
        displayName: '',
        createdAt: DateTime.now(),
      );
}
