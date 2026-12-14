import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

void showAppSnack(BuildContext context, String message) {
  // Capture messenger immediately — never look it up after notifyListeners /
  // route rebuilds (avoids InheritedElement ancestor assertions).
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  final text = message;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    try {
      messenger
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.charcoal,
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 88),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.md),
            ),
            content: Text(
              text,
              style: const TextStyle(
                color: AppColors.lime,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        );
    } catch (_) {
      // Messenger may have been disposed with its route.
    }
  });
}

Future<void> showAppSheet({
  required BuildContext context,
  required String title,
  required String body,
  String primaryLabel = 'Got it',
  VoidCallback? onPrimary,
  String? secondaryLabel,
  VoidCallback? onSecondary,
}) {
  if (!context.mounted) return Future<void>.value();

  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) {
      final bottom = MediaQuery.paddingOf(ctx).bottom;
      return Container(
        margin: const EdgeInsets.all(12),
        padding: EdgeInsets.fromLTRB(20, 18, 20, 16 + bottom),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(AppRadii.xxl),
          boxShadow: AppShadows.lift,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.softGray,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.3,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              body,
              style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                    color: AppColors.muted,
                    height: 1.45,
                  ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                if (secondaryLabel != null) ...[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        // Defer so sheet unmount finishes before next nav/snack.
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          onSecondary?.call();
                        });
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.charcoal,
                        side: BorderSide(color: AppColors.softGray),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadii.md),
                        ),
                      ),
                      child: Text(secondaryLabel),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        onPrimary?.call();
                      });
                    },
                    child: Text(primaryLabel),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    },
  );
}
