import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_layout.dart';
import '../../core/api/api_exception.dart';
import '../../core/photos/photo_picker.dart';
import '../../data/my_profile_controller.dart';
import '../../shared/widgets/app_banner.dart';
import '../../shared/widgets/app_top_bar.dart';
import 'edit_profile_form.dart';

/// The Edit profile page (`/profile/edit`): the user changes the name, the
/// photo, the 3 texts and the genres.
///
/// Figma: "Music Room — Edit profile" (`17:48887`). It starts from the profile
/// that the Profile tab loaded ([myProfileProvider]), so it asks the backend
/// again only when that profile is not there (a reload of the page on this
/// address): a spinner while it loads, and the error with *Try again* when it
/// fails, like the Profile tab. When the profile is there it shows the form
/// ([EditProfileForm]), and the form saves through [MyProfileController.save]:
/// the profile that the backend answers replaces the one in memory, so the
/// Profile tab shows the change at once. The photo is chosen with
/// [photoPickerProvider] and sent with [MyProfileController.setPhoto] or
/// [MyProfileController.removePhoto] (mini phase 8.3).
class EditProfilePage extends ConsumerWidget {
  const EditProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(myProfileProvider);

    return Scaffold(
      body: SafeArea(
        child: profile.when(
          data: (loaded) => EditProfileForm(
            profile: loaded,
            onSave: (changes) =>
                ref.read(myProfileProvider.notifier).save(changes),
            // The photo (mini phase 8.3): the gallery or the camera, then the backend.
            pickPhoto: (source) => ref.read(photoPickerProvider).pick(source),
            onUploadPhoto: (photo) =>
                ref.read(myProfileProvider.notifier).setPhoto(photo),
            onRemovePhoto: () =>
                ref.read(myProfileProvider.notifier).removePhoto(),
          ),
          loading: () => const _Waiting(),
          error: (error, stackTrace) => _Waiting(
            problem: ApiException.from(error).message,
            onTryAgain: () => ref.read(myProfileProvider.notifier).reload(),
          ),
        ),
      ),
    );
  }
}

/// The page while the profile is not there: the top bar (without *Save*), and a
/// spinner or the error. On a wide window they keep the width of the form column
/// of a tablet, in the middle (bonus VI.1).
class _Waiting extends StatelessWidget {
  const _Waiting({this.problem, this.onTryAgain});

  /// The sentence of the problem, or `null` while the profile loads.
  final String? problem;

  final VoidCallback? onTryAgain;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        if (WindowSize.forWidth(width).isCompact) {
          return _page(context, side: 20);
        }
        return _page(
          context,
          side: AppLayout.sideInset(width, maxWidth: AppLayout.formMaxWidth),
          contentMaxWidth: AppLayout.formMaxWidth,
        );
      },
    );
  }

  Widget _page(
    BuildContext context, {
    required double side,
    double? contentMaxWidth,
  }) {
    return Column(
      children: [
        AppTopBar(
          title: 'Edit profile',
          onBack: () => context.go(AppRoutes.profile),
          contentMaxWidth: contentMaxWidth,
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(side, 24, side, 32),
            child: problem == null
                ? const Padding(
                    padding: EdgeInsets.only(top: 56),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: AppColors.accentCyan,
                        semanticsLabel: 'Loading your profile',
                      ),
                    ),
                  )
                : AppBanner(
                    kind: AppBannerKind.error,
                    message: problem!,
                    linkLabel: 'Try again',
                    onLinkPressed: onTryAgain,
                  ),
          ),
        ),
      ],
    );
  }
}
