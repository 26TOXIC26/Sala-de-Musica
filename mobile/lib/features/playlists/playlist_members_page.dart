import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_layout.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../core/api/api_exception.dart';
import '../../data/my_profile_controller.dart';
import '../../data/playlist.dart';
import '../../data/playlist_detail_controller.dart';
import '../../data/playlist_member.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/app_banner.dart';
import '../../shared/widgets/premium_banner.dart';
import '../../shared/widgets/app_image.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/primary_button.dart';
import '../../shared/widgets/responsive_layout.dart';
import '../../shared/widgets/status_pill.dart';
import '../events/event_cover_placeholder.dart';
import '../profile/my_profile_button.dart';
import 'member_row.dart';
import 'playlist_invite_sheet.dart';
import 'playlist_text.dart';

class PlaylistMembersPage extends ConsumerStatefulWidget {
  const PlaylistMembersPage({super.key, required this.playlistId});

  final String playlistId;

  @override
  ConsumerState<PlaylistMembersPage> createState() =>
      _PlaylistMembersPageState();
}

class _PlaylistMembersPageState extends ConsumerState<PlaylistMembersPage> {
  String? _menuOf;

  final Set<String> _busy = {};

  String? _problem;

  bool _premiumNeeded = false;

  Future<void> Function()? _again;

  String? _notice;

  PlaylistDetailController get _controller =>
      ref.read(playlistDetailProvider(widget.playlistId).notifier);

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.playlistEditorFor(widget.playlistId));
    }
  }

  Future<void> _run(PlaylistMember member, Future<void> Function() call) async {
    if (_busy.contains(member.userId)) return;
    setState(() {
      _menuOf = null;
      _problem = null;
      _premiumNeeded = false;
      _notice = null;
      _busy.add(member.userId);
    });
    try {
      await call();
    } catch (error) {
      if (!mounted) return;
      final problem = ApiException.from(error);
      setState(() {
        _problem = problem.message;
        _premiumNeeded = problem.premiumRequired;
        _again = problem.premiumRequired ? () => _run(member, call) : null;
      });
    } finally {
      if (mounted) setState(() => _busy.remove(member.userId));
    }
  }

  Future<void> _invite() async {
    setState(() {
      _menuOf = null;
      _problem = null;
      _premiumNeeded = false;
      _notice = null;
    });
    final added = await showPlaylistInviteSheet(
      context,
      playlistId: widget.playlistId,
    );
    if (added == null || !mounted) return;
    setState(() {
      _notice = added == 1
          ? 'Added 1 collaborator.'
          : 'Added $added collaborators.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final detail = ref.watch(playlistDetailProvider(widget.playlistId));
    final myId = ref.watch(myProfileProvider).value?.id;
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final layout = _MembersLayout.of(constraints.maxWidth);
            return Column(
              children: [
                AppTopBar(
                  title: 'Collaborators',
                  onBack: _back,
                  trailing: MyProfileButton(
                    onPressed: () => context.go(AppRoutes.profile),
                  ),
                  contentMaxWidth: layout.maxWidth,
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      layout.side,
                      20,
                      layout.side,
                      32,
                    ),
                    child: detail.when(
                      data: (data) => _content(data, layout, myId),
                      loading: () => const Padding(
                        padding: EdgeInsets.only(top: 56),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: AppColors.accentCyan,
                            semanticsLabel: 'Loading the people',
                          ),
                        ),
                      ),
                      error: (error, stackTrace) => _narrow(
                        layout,
                        AppBanner(
                          kind: AppBannerKind.error,
                          message: ApiException.from(error).message,
                          linkLabel: 'Try again',
                          onLinkPressed: _controller.reload,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _narrow(_MembersLayout layout, Widget child) {
    if (!layout.twoColumns) return child;
    return ContentWidth(maxWidth: _MembersLayout.columnMaxWidth, child: child);
  }

  Widget _content(PlaylistDetail data, _MembersLayout layout, String? myId) {
    final playlist = data.playlist;
    final members = data.members;
    final iAmOwner = playlist.isMine;
    final about = [
      _SummaryCard(playlist: playlist),
      if (iAmOwner) ...[
        const SizedBox(height: 24),
        PrimaryButton(
          label: 'Invite a friend',
          iconAsset: 'assets/icons/user_round_plus.svg',
          onPressed: _invite,
        ),
      ],
      if (_notice != null) ...[
        const SizedBox(height: 24),
        AppBanner(
          kind: AppBannerKind.success,
          message: _notice!,
          linkLabel: 'Dismiss',
          onLinkPressed: () => setState(() => _notice = null),
        ),
      ],
      if (_problem != null) ...[
        const SizedBox(height: 24),
        if (_premiumNeeded)
          PremiumBanner(message: _problem!, onSwitched: () => _again?.call())
        else
          AppBanner(
            kind: AppBannerKind.error,
            message: _problem!,
            linkLabel: 'Dismiss',
            onLinkPressed: () => setState(() => _problem = null),
          ),
      ],
    ];
    final people = [
      Text(
        members.length == 1 ? '1 MEMBER' : '${members.length} MEMBERS',
        style: AppText.body12Medium.copyWith(
          color: AppColors.accentCyan,
          height: 18 / 12,
          letterSpacing: 0.8,
        ),
      ),
      const SizedBox(height: 24),
      for (var i = 0; i < members.length; i++) ...[
        if (i > 0) const SizedBox(height: 12),
        _row(members[i], myId: myId, iAmOwner: iAmOwner),
      ],
    ];
    if (!layout.twoColumns) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [...about, const SizedBox(height: 24), ...people],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: _MembersLayout.aboutWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: about,
          ),
        ),
        const SizedBox(width: AppLayout.columnGap),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: people,
          ),
        ),
      ],
    );
  }

  Widget _row(
    PlaylistMember member, {
    required String? myId,
    required bool iAmOwner,
  }) {
    final isMe = myId != null && member.userId == myId;
    final canChange = iAmOwner && member.role != PlaylistRole.owner;
    final avatar = avatarImage(member.avatarUrl);
    final open = _menuOf == member.userId;
    return MemberRow(
      key: ValueKey(member.userId),
      name: isMe ? '${member.name} (You)' : member.name,
      role: member.role,
      avatar: avatar,
      premium: member.premium,
      userId: member.userId,
      menuOpen: open,
      onMore: canChange && !_busy.contains(member.userId)
          ? () => setState(() => _menuOf = open ? null : member.userId)
          : null,
      onChangeRole: () => _run(
        member,
        () => _controller.changeRole(
          member.userId,
          member.role == PlaylistRole.editor
              ? PlaylistRole.viewer
              : PlaylistRole.editor,
        ),
      ),
      onRemove: () =>
          _run(member, () => _controller.removeMember(member.userId)),
    );
  }
}

class _MembersLayout {
  const _MembersLayout._({
    required this.side,
    this.maxWidth,
    this.twoColumns = false,
  });

  factory _MembersLayout.of(double width) {
    final size = WindowSize.forWidth(width);
    if (size.isCompact) {
      return _MembersLayout._(side: AppLayout.pagePadding(size));
    }
    if (!size.atLeast(WindowSize.expanded)) {
      return _MembersLayout._(
        side: AppLayout.sideInset(width, maxWidth: columnMaxWidth),
        maxWidth: columnMaxWidth,
      );
    }
    return _MembersLayout._(
      side: AppLayout.sideInset(width, maxWidth: twoColumnsMaxWidth),
      maxWidth: twoColumnsMaxWidth,
      twoColumns: true,
    );
  }

  static const double columnMaxWidth = 600;

  static const double twoColumnsMaxWidth = 1040;

  static const double aboutWidth = 360;

  final double side;

  final double? maxWidth;

  final bool twoColumns;
}

const _noPicture = EventCoverPlaceholder(noteHeight: 24);

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.playlist});

  final Playlist playlist;

  @override
  Widget build(BuildContext context) {
    final cover = playlistCover(playlist);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(12),
        boxShadow: AppShadows.card,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: 64,
                    height: 64,
                    child: cover == null
                        ? _noPicture
                        : AppImage(
                            image: cover,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                _noPicture,
                          ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    playlist.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.title18.copyWith(
                      height: 28 / 18,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (playlist.isPublic)
                  const StatusPill(
                    text: 'Public',
                    background: AppColors.surfaceChip,
                    color: AppColors.textSoft,
                  )
                else
                  StatusPill(
                    text: 'Private',
                    background: AppColors.surfaceWarningTint,
                    color: AppColors.statusWarning,
                    leading: const StatusPillIcon(
                      'assets/icons/lock_keyhole_12.svg',
                      AppColors.statusWarning,
                    ),
                  ),
                if (playlist.requiresLicense)
                  StatusPill(
                    text: 'Only invited can edit',
                    background: AppColors.surfaceTealTint,
                    color: AppColors.actionPrimary,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
