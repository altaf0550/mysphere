import 'dart:io';

import 'package:flutter/material.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/features/profile/domain/entities/user_profile.dart';

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.profile,
    this.size = 72,
    this.showEditBadge = false,
    this.onTap,
  });

  final UserProfile profile;
  final double size;
  final bool showEditBadge;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final avatar = _AvatarContent(profile: profile, size: size);

    if (!showEditBadge && onTap == null) return avatar;

    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          avatar,
          if (showEditBadge)
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: size * 0.32,
                height: size * 0.32,
                decoration: BoxDecoration(
                  color: context.portfolioColor,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: context.surfaceColor,
                    width: 2,
                  ),
                ),
                child: Icon(
                  AppIcons.camera,
                  size: size * 0.16,
                  color: Colors.white,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _AvatarContent extends StatelessWidget {
  const _AvatarContent({required this.profile, required this.size});

  final UserProfile profile;
  final double size;

  @override
  Widget build(BuildContext context) {
    final url = profile.avatarUrl?.trim();
    final path = profile.avatarPath;
    final hasLocal = path != null && File(path).existsSync();
    final hasRemote = url != null && url.isNotEmpty;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            context.portfolioColor,
            context.inflowColor,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: context.portfolioColor.withValues(alpha: 0.25),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipOval(
        child: hasRemote
            ? Image.network(
                url,
                fit: BoxFit.cover,
                width: size,
                height: size,
                errorBuilder: (_, error, stackTrace) => hasLocal
                    ? Image.file(
                        File(path),
                        fit: BoxFit.cover,
                        width: size,
                        height: size,
                      )
                    : _Initials(initials: profile.initials, size: size),
              )
            : hasLocal
                ? Image.file(
                    File(path),
                    fit: BoxFit.cover,
                    width: size,
                    height: size,
                    errorBuilder: (_, error, stackTrace) =>
                        _Initials(initials: profile.initials, size: size),
                  )
                : _Initials(initials: profile.initials, size: size),
      ),
    );
  }
}

class _Initials extends StatelessWidget {
  const _Initials({required this.initials, required this.size});

  final String initials;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        initials,
        style: TextStyle(
          color: Colors.white,
          fontSize: size * 0.34,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
