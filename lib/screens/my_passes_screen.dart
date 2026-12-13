import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/flippable_pass_card.dart';

class MyPassesScreen extends StatelessWidget {
  const MyPassesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final passes = context.watch<AppState>().passes;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'My Passes',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                  ),
                  Text(
                    'Your boarding wallet · tap a pass to flip',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.muted,
                        ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: passes.isEmpty
                  ? _EmptyWallet()
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
                      physics: const BouncingScrollPhysics(),
                      itemCount: passes.length,
                      separatorBuilder: (context, index) => const SizedBox(height: 16),
                      itemBuilder: (context, index) {
                        return FlippablePassCard(pass: passes[index])
                            .animate(delay: (80 * index).ms)
                            .fadeIn(duration: 420.ms)
                            .slideY(begin: 0.14, curve: Curves.easeOutCubic)
                            .scale(
                              begin: const Offset(0.96, 0.96),
                              curve: Curves.easeOutBack,
                            );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyWallet extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(28),
                boxShadow: AppShadows.soft,
              ),
              child: const Icon(
                Icons.confirmation_number_outlined,
                size: 40,
                color: AppColors.charcoal,
              ),
            )
                .animate()
                .fadeIn(duration: 400.ms)
                .scale(
                  begin: const Offset(0.9, 0.9),
                  curve: Curves.easeOutBack,
                ),
            const SizedBox(height: 20),
            Text(
              'No passes yet',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Book a ride from Explore and your 3D boarding pass will land here.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.muted,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
