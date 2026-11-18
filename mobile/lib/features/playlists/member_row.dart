import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../data/playlist.dart';
import '../../shared/widgets/name_line.dart';
import '../../shared/widgets/person_avatar.dart';
import '../../shared/widgets/status_pill.dart';

/// One person of a playlist on the Members page: the picture, the name, the pill of the
/// role, and (for the owner, on the other people) the round button with three dots that opens
/// the menu *Make viewer* / *Make editor* and *Remove from playlist*.
///
/// Figma: *List row* (`17:52472`): a card (the card color, corners of 12, 16 inside, 12 between
/// the parts), a round picture of 44, the name (Inter Semi Bold 14, a line of 22), the pill, and
/// a round button of 32 (the raised color) with a dots icon of 16. **The menu** (`17:50084`) is
/// 8 under the row, at the right edge: 236 wide, the raised color, corners of 12, 8 inside,
/// the shadow of a card; two lines of 12 + 18 + 12 with an icon of 16, 12 apart: the words in
/// the main color, and *Remove from playlist* in the error color.
class MemberRow extends StatelessWidget {
  const MemberRow({
    super.key,
    required this.name,
    required this.role,
    this.avatar,
    this.premium = false,
    this.userId,
    this.onMore,
    this.menuOpen = false,
    this.onChangeRole,
    this.onRemove,
  });

  /// The name to show (*Maya Lin (You)* for the user).
  final String name;

  final PlaylistRole role;

  /// The picture of the person, or `null` for the default one.
  final ImageProvider? avatar;

  /// `true` for a member on the Premium offer (bonus VI.3): the ring of the primary color.
  final bool premium;

  /// The id of the person. With it the picture and the name open their profile (mini phase
  /// 8.6); without it they are only a picture and words.
  final String? userId;

  /// What the three dots do. `null`: the button is not drawn (the user cannot change this
  /// person).
  final VoidCallback? onMore;

  /// `true`: the menu is open under the row.
  final bool menuOpen;

  /// What *Make viewer* or *Make editor* does.
  final VoidCallback? onChangeRole;

  /// What *Remove from playlist* does.
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                PersonAvatar(
                  name: name,
                  size: 44,
                  image: avatar,
                  userId: userId,
                  premium: premium,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: NameLine(
                    name: name,
                    userId: userId,
                    style: AppText.body14SemiBold.copyWith(height: 22 / 14),
                  ),
                ),
                const SizedBox(width: 12),
                _RolePill(role),
                if (onMore != null) ...[
                  const SizedBox(width: 12),
                  _MoreButton(name: name, onPressed: onMore!),
                ],
              ],
            ),
          ),
        ),
        if (menuOpen)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Align(
              alignment: Alignment.centerRight,
              child: _Menu(
                role: role,
                onChangeRole: onChangeRole,
                onRemove: onRemove,
              ),
            ),
          ),
      ],
    );
  }
}

/// The pill of a role: *Owner* (the warning tint), *Editor* (the teal tint, the cyan words),
/// *Viewer* (the chip color, the soft words).
class _RolePill extends StatelessWidget {
  const _RolePill(this.role);

  final PlaylistRole role;

  @override
  Widget build(BuildContext context) {
    final (text, background, color) = switch (role) {
      PlaylistRole.owner => (
        'Owner',
        AppColors.surfaceWarningTint,
        AppColors.statusWarning,
      ),
      PlaylistRole.editor => (
        'Editor',
        AppColors.surfaceTealTint,
        AppColors.actionPrimary,
      ),
      PlaylistRole.viewer => (
        'Viewer',
        AppColors.surfaceChip,
        AppColors.textSoft,
      ),
    };
    return StatusPill(text: text, background: background, color: color);
  }
}

class _MoreButton extends StatelessWidget {
  const _MoreButton({required this.name, required this.onPressed});

  final String name;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      label: 'More options for $name',
      onTap: onPressed,
      excludeSemantics: true,
      child: Material(
        color: AppColors.surfaceRaised,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 32,
            height: 32,
            child: Center(
              child: SvgPicture.asset(
                'assets/icons/ellipsis_16.svg',
                height: 16,
                colorFilter: const ColorFilter.mode(
                  AppColors.textPrimary,
                  BlendMode.srcIn,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The menu under a row: 236 wide.
class _Menu extends StatelessWidget {
  const _Menu({
    required this.role,
    required this.onChangeRole,
    required this.onRemove,
  });

  final PlaylistRole role;
  final VoidCallback? onChangeRole;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final toViewer = role == PlaylistRole.editor;
    return SizedBox(
      width: 236,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surfaceRaised,
          borderRadius: BorderRadius.circular(12),
          boxShadow: AppShadows.card,
        ),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            children: [
              _MenuItem(
                icon: toViewer
                    ? 'assets/icons/headphones_16.svg'
                    : 'assets/icons/pencil_14.svg',
                label: toViewer ? 'Make viewer' : 'Make editor',
                color: AppColors.textPrimary,
                onPressed: onChangeRole,
              ),
              _MenuItem(
                icon: 'assets/icons/user_round_minus_16.svg',
                label: 'Remove from playlist',
                color: AppColors.textError,
                onPressed: onRemove,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  const _MenuItem({
    required this.icon,
    required this.label,
    required this.color,
    required this.onPressed,
  });

  final String icon;
  final String label;
  final Color color;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      onTap: onPressed,
      excludeSemantics: true,
      child: InkWell(
        onTap: onPressed ?? () {},
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              SvgPicture.asset(
                icon,
                height: 16,
                colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: AppText.body12.copyWith(color: color, height: 18 / 12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
