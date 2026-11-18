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

class _Waiting extends StatelessWidget {
  const _Waiting({this.problem, this.onTryAgain});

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
