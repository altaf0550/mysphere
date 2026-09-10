class UserProfile {
  const UserProfile({
    required this.displayName,
    this.uid,
    this.email,
    this.phone,
    this.bio,
    this.avatarPath,
    this.avatarUrl,
    required this.createdAt,
  });

  final String? uid;
  final String displayName;
  final String? email;
  final String? phone;
  final String? bio;
  final String? avatarPath;
  final String? avatarUrl;
  final DateTime createdAt;

  bool get hasAvatar {
    if (avatarUrl != null && avatarUrl!.trim().isNotEmpty) return true;
    return avatarPath != null && avatarPath!.trim().isNotEmpty;
  }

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
    String? uid,
    String? displayName,
    String? email,
    String? phone,
    String? bio,
    String? avatarPath,
    String? avatarUrl,
    DateTime? createdAt,
    bool clearEmail = false,
    bool clearPhone = false,
    bool clearBio = false,
    bool clearAvatar = false,
  }) {
    return UserProfile(
      uid: uid ?? this.uid,
      displayName: displayName ?? this.displayName,
      email: clearEmail ? null : (email ?? this.email),
      phone: clearPhone ? null : (phone ?? this.phone),
      bio: clearBio ? null : (bio ?? this.bio),
      avatarPath: clearAvatar ? null : (avatarPath ?? this.avatarPath),
      avatarUrl: clearAvatar ? null : (avatarUrl ?? this.avatarUrl),
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
    if (uid != null) 'uid': uid,
    'displayName': displayName,
    'email': email,
    'phone': phone,
    'bio': bio,
    'avatarPath': avatarPath,
    'avatarUrl': avatarUrl,
    'createdAt': createdAt.toIso8601String(),
  };

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      uid: json['uid'] as String?,
      displayName: json['displayName'] as String? ?? '',
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      bio: json['bio'] as String?,
      avatarPath: json['avatarPath'] as String?,
      avatarUrl: json['avatarUrl'] as String?,
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  factory UserProfile.empty() =>
      UserProfile(displayName: '', createdAt: DateTime.now());
}
