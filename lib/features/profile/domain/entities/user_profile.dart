class UserProfile {
  const UserProfile({
    required this.displayName,
    this.uid,
    this.email,
    this.phone,
    this.bio,
    this.username,
    this.dateOfBirth,
    this.avatarPath,
    this.avatarUrl,
    required this.createdAt,
  });

  final String? uid;
  final String displayName;
  final String? email;
  final String? phone;
  final String? bio;
  final String? username;
  final DateTime? dateOfBirth;
  final String? avatarPath;
  final String? avatarUrl;
  final DateTime createdAt;

  bool get hasAvatar {
    if (avatarUrl != null && avatarUrl!.trim().isNotEmpty) return true;
    return avatarPath != null && avatarPath!.trim().isNotEmpty;
  }

  bool get isSetup => displayName.trim().isNotEmpty;

  bool get hasUsername =>
      username != null && username!.trim().isNotEmpty;

  bool get hasDateOfBirth => dateOfBirth != null;

  int? get ageYears {
    final dob = dateOfBirth;
    if (dob == null) return null;
    final now = DateTime.now();
    var age = now.year - dob.year;
    final hadBirthday = now.month > dob.month ||
        (now.month == dob.month && now.day >= dob.day);
    if (!hadBirthday) age -= 1;
    return age < 0 ? null : age;
  }

  /// Profile setup score for the Profile ring (0–100).
  ///
  /// Weights: name, username, DOB, photo. Modules / cadence live in settings
  /// prefs and are added by [profileCompletionPercent].
  int get fieldCompletionPercent {
    var score = 0;
    if (displayName.trim().isNotEmpty) score += 35;
    if (hasUsername) score += 25;
    if (hasDateOfBirth) score += 20;
    if (hasAvatar) score += 20;
    return score.clamp(0, 100);
  }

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
    if (hasUsername) return '@${username!.trim()}';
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
    String? username,
    DateTime? dateOfBirth,
    String? avatarPath,
    String? avatarUrl,
    DateTime? createdAt,
    bool clearEmail = false,
    bool clearPhone = false,
    bool clearBio = false,
    bool clearUsername = false,
    bool clearDateOfBirth = false,
    bool clearAvatar = false,
  }) {
    return UserProfile(
      uid: uid ?? this.uid,
      displayName: displayName ?? this.displayName,
      email: clearEmail ? null : (email ?? this.email),
      phone: clearPhone ? null : (phone ?? this.phone),
      bio: clearBio ? null : (bio ?? this.bio),
      username: clearUsername ? null : (username ?? this.username),
      dateOfBirth: clearDateOfBirth ? null : (dateOfBirth ?? this.dateOfBirth),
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
    'username': username,
    if (dateOfBirth != null) 'dateOfBirth': dateOfBirth!.toIso8601String(),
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
      username: json['username'] as String?,
      dateOfBirth: DateTime.tryParse(json['dateOfBirth'] as String? ?? ''),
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

/// Combines profile fields with module / cadence prefs for the Profile ring.
int profileCompletionPercent({
  required UserProfile profile,
  required bool modulesConfigured,
  required bool incomeCadenceSet,
}) {
  final base = profile.fieldCompletionPercent;
  // Reserve 20 points for “app setup” (modules + income rhythm).
  var extras = 0;
  if (modulesConfigured) extras += 10;
  if (incomeCadenceSet) extras += 10;
  // Scale field score into 80 so total stays 0–100.
  final scaled = (base * 0.8).round();
  return (scaled + extras).clamp(0, 100);
}
