import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Forced cancel-reason picker for drivers (and optional passenger cancels).
Future<String?> showCancelReasonSheet({
  required BuildContext context,
  required String title,
  String subtitle =
      'Passengers with bookings will see this reason. Cancel is final.',
  int bookedCount = 0,
  List<String> reasons = const [
    'Vehicle issue / breakdown',
    'Personal emergency',
    'Schedule or route changed',
    'Not enough passengers',
    'Weather / road conditions',
    'Other',
  ],
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _CancelReasonBody(
      title: title,
      subtitle: subtitle,
      bookedCount: bookedCount,
      reasons: reasons,
    ),
  );
}

class _CancelReasonBody extends StatefulWidget {
  const _CancelReasonBody({
    required this.title,
    required this.subtitle,
    required this.bookedCount,
    required this.reasons,
  });

  final String title;
  final String subtitle;
  final int bookedCount;
  final List<String> reasons;

  @override
  State<_CancelReasonBody> createState() => _CancelReasonBodyState();
}

class _CancelReasonBodyState extends State<_CancelReasonBody> {
  String? _selected;
  final _other = TextEditingController();

  @override
  void dispose() {
    _other.dispose();
    super.dispose();
  }

  bool get _canSubmit {
    if (_selected == null) return false;
    if (_selected == 'Other') return _other.text.trim().length >= 3;
    return true;
  }

  String get _resolvedReason {
    if (_selected == 'Other') return _other.text.trim();
    return _selected ?? '';
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(AppRadii.xxl),
          boxShadow: AppShadows.lift,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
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
            const SizedBox(height: 14),
            Text(
              widget.title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.3,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              widget.subtitle,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.muted,
                    height: 1.4,
                  ),
            ),
            if (widget.bookedCount > 0) ...[
              const SizedBox(height: 10),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFFECACA)),
                ),
                child: Text(
                  '${widget.bookedCount} passenger'
                  '${widget.bookedCount == 1 ? '' : 's'} already booked — '
                  'they will be notified with your reason.',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: const Color(0xFFB91C1C),
                        fontWeight: FontWeight.w700,
                        height: 1.35,
                      ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            Text(
              'Select a reason',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final reason in widget.reasons)
                  ChoiceChip(
                    label: Text(reason),
                    selected: _selected == reason,
                    onSelected: (_) => setState(() => _selected = reason),
                    selectedColor: AppColors.lime,
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _selected == reason
                          ? AppColors.charcoal
                          : AppColors.text,
                    ),
                    side: BorderSide(
                      color: _selected == reason
                          ? AppColors.lime
                          : AppColors.softGray,
                    ),
                    backgroundColor: AppColors.card,
                  ),
              ],
            ),
            if (_selected == 'Other') ...[
              const SizedBox(height: 12),
              TextField(
                controller: _other,
                maxLines: 2,
                maxLength: 120,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Tell passengers why (min 3 chars)',
                  filled: true,
                  fillColor: AppColors.background,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: AppColors.softGray),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: AppColors.softGray),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.charcoal,
                      side: BorderSide(color: AppColors.softGray),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadii.md),
                      ),
                    ),
                    child: const Text('Keep ride'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _canSubmit
                        ? () => Navigator.of(context).pop(_resolvedReason)
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFDC2626),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor:
                          const Color(0xFFDC2626).withValues(alpha: 0.35),
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadii.md),
                      ),
                    ),
                    child: const Text(
                      'Cancel ride',
                      style: TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
