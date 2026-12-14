import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/ride_model.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

Future<void> showRideDetailSheet(BuildContext context, RideModel ride) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => RideDetailSheet(ride: ride),
  );
}

class RideDetailSheet extends StatefulWidget {
  const RideDetailSheet({super.key, required this.ride});

  final RideModel ride;

  @override
  State<RideDetailSheet> createState() => _RideDetailSheetState();
}

class _RideDetailSheetState extends State<RideDetailSheet> {
  int _seats = 1;
  bool _booking = false;

  @override
  void initState() {
    super.initState();
    _seats = widget.ride.seatsAvailable > 0 ? 1 : 0;
  }

  int get _total => widget.ride.priceInr * _seats;

  Future<void> _book() async {
    if (_seats < 1 || _booking) return;
    setState(() => _booking = true);

    // Capture messengers/nav BEFORE any await or pop — sheet context dies on pop.
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final appState = context.read<AppState>();

    await Future<void>.delayed(const Duration(milliseconds: 450));
    if (!mounted) return;

    try {
      final pass = appState.bookRide(widget.ride, _seats);
      final msg = pass.status == BookingStatus.confirmed
          ? 'Confirmed! Pass #${pass.bookingId} · PIN ${pass.pickupPin}'
          : 'Request sent · awaiting driver approval';
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.charcoal,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 88),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          content: Text(
            msg,
            style: const TextStyle(
              color: AppColors.lime,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _booking = false);
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not book this ride. Try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ride = widget.ride;
    final timeFmt = DateFormat('EEE, d MMM · h:mm a');
    final bottom = MediaQuery.paddingOf(context).bottom;

    return DraggableScrollableSheet(
      initialChildSize: 0.78,
      minChildSize: 0.5,
      maxChildSize: 0.94,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 42,
                height: 5,
                decoration: BoxDecoration(
                  color: AppColors.softGray,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottom),
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: AppColors.lime,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            ride.driverInitials,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w900),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      ride.driverName,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge
                                          ?.copyWith(
                                            fontWeight: FontWeight.w900,
                                          ),
                                    ),
                                  ),
                                  if (ride.isVerified) ...[
                                    const SizedBox(width: 6),
                                    const Icon(Icons.verified_rounded,
                                        color: AppColors.verified, size: 20),
                                  ],
                                ],
                              ),
                              Text(
                                '★ ${ride.rating} · ${ride.tripsCompleted} trips completed',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(color: AppColors.muted),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ).animate().fadeIn().slideY(begin: 0.08),
                    const SizedBox(height: 22),
                    _SectionCard(
                      child: Column(
                        children: [
                          _TimelineRow(
                            isStart: true,
                            title: ride.fromCity,
                            subtitle: ride.fromPoint,
                            time: timeFmt.format(ride.departureTime),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(left: 11),
                            child: Row(
                              children: [
                                Container(
                                  width: 2,
                                  height: 28,
                                  color: AppColors.softGray,
                                ),
                                const SizedBox(width: 18),
                                Text(
                                  '${ride.durationLabel} · ${ride.distanceKm.toStringAsFixed(0)} km',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelMedium
                                      ?.copyWith(
                                        color: AppColors.muted,
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                              ],
                            ),
                          ),
                          _TimelineRow(
                            isStart: false,
                            title: ride.toCity,
                            subtitle: ride.toPoint,
                            time: ride.durationLabel,
                          ),
                        ],
                      ),
                    ).animate().fadeIn(delay: 80.ms),
                    const SizedBox(height: 14),
                    _SectionCard(
                      child: Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                              ride.isBike
                                  ? Icons.two_wheeler_rounded
                                  : ride.isEv
                                      ? Icons.electric_car_rounded
                                      : Icons.directions_car_filled_rounded,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  ride.carModel,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(fontWeight: FontWeight.w800),
                                ),
                                Text(
                                  '${ride.carColor} · ${ride.plateNumber}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(color: AppColors.muted),
                                ),
                                if (ride.isBike) ...[
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 6,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.charcoal,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Text(
                                          '1 Seat Only',
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelSmall
                                              ?.copyWith(
                                                color: AppColors.lime,
                                                fontWeight: FontWeight.w800,
                                              ),
                                        ),
                                      ),
                                      if (ride.helmetProvided)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.lime
                                                .withValues(alpha: 0.25),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: Text(
                                            'Extra Helmet',
                                            style: Theme.of(context)
                                                .textTheme
                                                .labelSmall
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w800,
                                                ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (ride.instantBook)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.charcoal,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                'Instant',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      color: AppColors.lime,
                                      fontWeight: FontWeight.w800,
                                    ),
                              ),
                            ),
                        ],
                      ),
                    ).animate().fadeIn(delay: 120.ms),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: ride.vibeTags
                          .map(
                            (tag) => Chip(
                              label: Text(tag),
                              backgroundColor: AppColors.card,
                              side: const BorderSide(color: AppColors.softGray),
                            ),
                          )
                          .toList(),
                    ),
                    if (ride.driverNote.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      _SectionCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Driver note',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              ride.driverNote,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(color: AppColors.muted, height: 1.35),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (ride.reviews.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      Text(
                        'Member reviews',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(height: 10),
                      ...ride.reviews.map(
                        (r) => Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.card,
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: AppShadows.soft,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    r.author,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(fontWeight: FontWeight.w800),
                                  ),
                                  const Spacer(),
                                  Text(
                                    '★ ${r.rating}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelLarge
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                r.comment,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(color: AppColors.muted),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                r.whenLabel,
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(color: AppColors.muted),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 22),
                    Text(
                      'Seats',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 10),
                    _SeatSelector(
                      seats: _seats,
                      maxSeats: ride.seatsAvailable,
                      onChanged: (v) => setState(() => _seats = v),
                    ).animate().fadeIn(delay: 160.ms),
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: AppShadows.soft,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Total',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(color: AppColors.muted),
                                ),
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 220),
                                  transitionBuilder: (child, anim) =>
                                      ScaleTransition(scale: anim, child: child),
                                  child: Text(
                                    '₹$_total',
                                    key: ValueKey(_total),
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineSmall
                                        ?.copyWith(fontWeight: FontWeight.w900),
                                  ),
                                ),
                                Text(
                                  ride.instantBook
                                      ? 'Instant book'
                                      : 'Needs driver approval',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(color: AppColors.muted),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          SizedBox(
                            width: 148,
                            child: _BookButton(
                              label: ride.instantBook ? 'Book · 1-tap' : 'Request',
                              loading: _booking,
                              enabled: _seats > 0 && ride.seatsAvailable > 0,
                              onTap: _book,
                            ),
                          ),
                        ],
                      ),
                    ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.1),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(22),
        boxShadow: AppShadows.soft,
      ),
      child: child,
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.isStart,
    required this.title,
    required this.subtitle,
    required this.time,
  });

  final bool isStart;
  final String title;
  final String subtitle;
  final String time;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: isStart ? AppColors.lime : AppColors.charcoal,
            shape: BoxShape.circle,
          ),
          child: Icon(
            isStart ? Icons.trip_origin : Icons.flag_rounded,
            size: 14,
            color: isStart ? AppColors.charcoal : AppColors.lime,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.muted,
                    ),
              ),
            ],
          ),
        ),
        Flexible(
          child: Text(
            time,
            textAlign: TextAlign.end,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
        ),
      ],
    );
  }
}

class _SeatSelector extends StatelessWidget {
  const _SeatSelector({
    required this.seats,
    required this.maxSeats,
    required this.onChanged,
  });

  final int seats;
  final int maxSeats;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppShadows.soft,
      ),
      child: Row(
        children: [
          Text(
            'How many seats?',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const Spacer(),
          _RoundIconButton(
            icon: Icons.remove_rounded,
            enabled: seats > 1,
            onTap: () => onChanged(seats - 1),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: Text(
                '$seats',
                key: ValueKey(seats),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
              ),
            ),
          ),
          _RoundIconButton(
            icon: Icons.add_rounded,
            enabled: seats < maxSeats,
            onTap: () => onChanged(seats + 1),
          ),
        ],
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({
    required this.icon,
    required this.onTap,
    required this.enabled,
  });

  final IconData icon;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedOpacity(
        opacity: enabled ? 1 : 0.35,
        duration: const Duration(milliseconds: 150),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: AppColors.charcoal),
        ),
      ),
    );
  }
}

class _BookButton extends StatefulWidget {
  const _BookButton({
    required this.onTap,
    required this.loading,
    required this.enabled,
    this.label = 'Book · 1-tap',
  });

  final VoidCallback onTap;
  final bool loading;
  final bool enabled;
  final String label;

  @override
  State<_BookButton> createState() => _BookButtonState();
}

class _BookButtonState extends State<_BookButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: widget.enabled ? AppColors.charcoal : AppColors.softGray,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: widget.enabled && !widget.loading ? widget.onTap : null,
        onHighlightChanged: (v) {
          if (!mounted || !widget.enabled) return;
          setState(() => _pressed = v);
        },
        borderRadius: BorderRadius.circular(18),
        splashColor: AppColors.lime.withValues(alpha: 0.25),
        child: AnimatedScale(
          scale: _pressed ? 0.97 : 1,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOutBack,
          child: Container(
            height: 54,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              boxShadow: widget.enabled ? AppShadows.limeGlow : null,
            ),
            child: widget.loading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: AppColors.lime,
                    ),
                  )
                : Text(
                    widget.label,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: widget.enabled
                              ? AppColors.lime
                              : AppColors.muted,
                          fontWeight: FontWeight.w800,
                        ),
                  ),
          ),
        ),
      ),
    );
  }
}
