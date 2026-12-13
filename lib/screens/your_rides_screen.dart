import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/ride_model.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/flippable_pass_card.dart';

class YourRidesScreen extends StatefulWidget {
  const YourRidesScreen({super.key});

  @override
  State<YourRidesScreen> createState() => _YourRidesScreenState();
}

class _YourRidesScreenState extends State<YourRidesScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Your rides',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                  ),
                  Text(
                    'Passenger & driver · cancel anytime',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.muted,
                        ),
                  ),
                  const SizedBox(height: 12),
                  TabBar(
                    controller: _tabs,
                    isScrollable: true,
                    tabAlignment: TabAlignment.start,
                    labelPadding: const EdgeInsets.only(right: 24),
                    indicatorColor: AppColors.lime,
                    indicatorWeight: 3,
                    labelColor: AppColors.charcoal,
                    unselectedLabelColor: AppColors.muted,
                    dividerColor: Colors.transparent,
                    labelStyle: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                    tabs: const [
                      Tab(text: 'As passenger'),
                      Tab(text: 'As driver'),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabs,
                children: const [
                  _PassengerRides(),
                  _DriverRides(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PassengerRides extends StatelessWidget {
  const _PassengerRides();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final upcoming = state.passengerUpcoming;
    final past = state.passengerPast;
    final cancelled = state.passes
        .where((p) =>
            p.asPassenger && p.status == BookingStatus.cancelled)
        .toList();

    if (upcoming.isEmpty && past.isEmpty && cancelled.isEmpty) {
      return const _EmptyState(
        title: 'No rides yet',
        subtitle: 'Book from Explore — your bookings & boarding passes land here.',
        icon: Icons.luggage_rounded,
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
      physics: const BouncingScrollPhysics(),
      children: [
        if (upcoming.isNotEmpty) ...[
          _SectionLabel('Upcoming'),
          const SizedBox(height: 10),
          ...upcoming.asMap().entries.map((e) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                children: [
                  FlippablePassCard(pass: e.value)
                      .animate(delay: (60 * e.key).ms)
                      .fadeIn()
                      .slideY(begin: 0.1),
                  const SizedBox(height: 10),
                  _BookingActions(pass: e.value),
                ],
              ),
            );
          }),
        ],
        if (past.isNotEmpty) ...[
          const SizedBox(height: 8),
          _SectionLabel('Past'),
          const SizedBox(height: 10),
          ...past.map((p) => _SimpleRideTile(pass: p)),
        ],
        if (cancelled.isNotEmpty) ...[
          const SizedBox(height: 16),
          _SectionLabel('Cancelled'),
          const SizedBox(height: 10),
          ...cancelled.map((p) => _SimpleRideTile(pass: p, muted: true)),
        ],
      ],
    );
  }
}

class _DriverRides extends StatelessWidget {
  const _DriverRides();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final published = state.myPublishedRides;
    final myIds = published.map((r) => r.id).toSet();
    final pending = state.passes
        .where((p) =>
            p.status == BookingStatus.pending && myIds.contains(p.ride.id))
        .toList();

    if (published.isEmpty) {
      return const _EmptyState(
        title: 'No published rides',
        subtitle: 'Tap Publish to offer seats and cut fuel costs.',
        icon: Icons.add_road_rounded,
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
      physics: const BouncingScrollPhysics(),
      children: [
        if (pending.isNotEmpty) ...[
          _SectionLabel('Booking requests'),
          const SizedBox(height: 10),
          ...pending.map((p) => _PendingRequestCard(pass: p)),
          const SizedBox(height: 16),
        ],
        _SectionLabel('Published'),
        const SizedBox(height: 10),
        ...published.map((ride) => _PublishedRideCard(ride: ride)),
      ],
    );
  }
}

class _BookingActions extends StatelessWidget {
  const _BookingActions({required this.pass});

  final BookedPass pass;

  @override
  Widget build(BuildContext context) {
    final statusColor = switch (pass.status) {
      BookingStatus.confirmed => AppColors.success,
      BookingStatus.pending => AppColors.warning,
      BookingStatus.cancelled => AppColors.muted,
    };
    final statusLabel = switch (pass.status) {
      BookingStatus.confirmed => 'Confirmed',
      BookingStatus.pending => 'Awaiting driver',
      BookingStatus.cancelled => 'Cancelled',
    };

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            statusLabel,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: statusColor,
                  fontWeight: FontWeight.w800,
                ),
          ),
        ),
        const Spacer(),
        if (pass.status != BookingStatus.cancelled)
          TextButton(
            onPressed: () {
              final hours =
                  pass.ride.departureTime.difference(DateTime.now()).inHours;
              final refund = hours > 24
                  ? 'Full refund (excl. service fee)'
                  : hours > 1
                      ? 'Partial refund'
                      : 'No refund · late cancel';
              final messenger = ScaffoldMessenger.of(context);
              context.read<AppState>().cancelBooking(pass.bookingId);
              messenger.showSnackBar(
                SnackBar(
                  behavior: SnackBarBehavior.floating,
                  backgroundColor: AppColors.charcoal,
                  margin: const EdgeInsets.fromLTRB(16, 0, 16, 88),
                  content: Text(
                    'Cancelled · $refund',
                    style: const TextStyle(
                      color: AppColors.lime,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              );
            },
            child: Text(
              'Cancel ride',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: Colors.redAccent,
                    fontWeight: FontWeight.w800,
                  ),
            ),
          ),
      ],
    );
  }
}

class _PendingRequestCard extends StatelessWidget {
  const _PendingRequestCard({required this.pass});

  final BookedPass pass;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${pass.seatsBooked} seat request · ₹${pass.totalInr}',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          Text(
            '${pass.ride.fromCity} → ${pass.ride.toCity}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.muted,
                ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () =>
                      context.read<AppState>().cancelBooking(pass.bookingId),
                  child: const Text('Decline'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: () =>
                      context.read<AppState>().approveBooking(pass.bookingId),
                  child: const Text('Approve'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PublishedRideCard extends StatelessWidget {
  const _PublishedRideCard({required this.ride});

  final RideModel ride;

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('EEE, d MMM · h:mm a');
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${ride.fromCity} → ${ride.toCity}',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            fmt.format(ride.departureTime),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.muted,
                ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              _Chip(text: '₹${ride.priceInr}/seat'),
              _Chip(text: '${ride.seatsAvailable}/${ride.seatsTotal} left'),
              _Chip(
                text: ride.instantBook ? 'Instant' : 'Manual approve',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SimpleRideTile extends StatelessWidget {
  const _SimpleRideTile({required this.pass, this.muted = false});

  final BookedPass pass;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('d MMM');
    return Opacity(
      opacity: muted ? 0.55 : 1,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${pass.ride.fromCity} → ${pass.ride.toCity}',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  Text(
                    '${fmt.format(pass.ride.departureTime)} · ₹${pass.totalInr}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.muted,
                        ),
                  ),
                ],
              ),
            ),
            Text(
              pass.status.name,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.muted,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w900,
          ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final String title;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(24),
                boxShadow: AppShadows.soft,
              ),
              child: Icon(icon, size: 36, color: AppColors.charcoal),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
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
