import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/ride_model.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/ride_request_sheet.dart';
import '../widgets/tilt_3d_card.dart';
import '../widgets/vehicle_type_badge.dart';
import 'ride_detail_sheet.dart';

class ResultsScreen extends StatefulWidget {
  const ResultsScreen({
    super.key,
    this.initialFrom,
    this.initialTo,
    this.initialDate,
    this.passengers = 1,
    this.recurringHint = false,
    this.initialVehicleFilter,
  });

  final String? initialFrom;
  final String? initialTo;
  final DateTime? initialDate;
  final int passengers;
  final bool recurringHint;
  /// 'all' | 'car' | 'bike' | 'instant' — synced with Explore filter.
  final String? initialVehicleFilter;

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  bool _lowestPrice = false;
  bool _verified = false;
  bool _womenOnly = false;
  bool _instantBook = false;
  bool _sameCompany = false;
  bool _sortByMatch = true;
  late String _vehicleFilter;
  /// Within Instant mode: all | car | bike
  String _instantVehicleSub = 'all';
  bool _appliedWomenDefault = false;

  bool get _isInstantMode => _vehicleFilter == 'instant';

  @override
  void initState() {
    super.initState();
    _vehicleFilter = widget.initialVehicleFilter ?? 'all';
    if (_isInstantMode) {
      _instantBook = true;
      _instantVehicleSub = 'all';
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_appliedWomenDefault) return;
    _appliedWomenDefault = true;
    // Only pre-select Women-Only for Pink pool — never hide mixed Instant rides.
    if (context.read<AppState>().communityFilter == 'pink') {
      _womenOnly = true;
    }
  }

  void _createAlert() {
    if (!mounted) return;
    final from = widget.initialFrom?.trim() ?? '';
    final to = widget.initialTo?.trim() ?? '';
    final messenger = ScaffoldMessenger.of(context);
    if (from.isEmpty || to.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Set both cities to create an alert.')),
      );
      return;
    }
    context.read<AppState>().addRideAlert(
          fromCity: from,
          toCity: to,
          date: widget.initialDate ?? DateTime.now(),
          passengers: widget.passengers,
        );
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.charcoal,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        content: Text(
          'Alert on · $from → $to',
          style: const TextStyle(
            color: AppColors.lime,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final queryFrom = widget.initialFrom?.trim();
    final queryTo = widget.initialTo?.trim();
    // Default chips stay OFF (_verified / _womenOnly start false) so new
    // publishes aren't hidden until the user explicitly toggles filters.
    // Instant mode: all Car+Bike instant rides, optionally narrowed by sub-filter.
    final String? searchVehicleType;
    final bool searchInstantBook;
    if (_isInstantMode) {
      searchInstantBook = true;
      searchVehicleType = switch (_instantVehicleSub) {
        'car' => 'car',
        'bike' => 'bike',
        _ => 'all', // typeOk all + instantBook => both car & bike Instant
      };
    } else {
      searchInstantBook = _instantBook;
      searchVehicleType = _vehicleFilter;
    }

    final rides = appState.searchRides(
      from: queryFrom,
      to: queryTo,
      date: widget.initialDate,
      passengers: widget.passengers,
      lowestPrice: _lowestPrice,
      verifiedOnly: _verified,
      womenOnly: _womenOnly,
      instantBook: searchInstantBook,
      sameCompany: _sameCompany,
      sortByMatch: _sortByMatch,
      vehicleType: searchVehicleType,
    );

    final from = (queryFrom?.isNotEmpty ?? false) ? queryFrom! : 'Anywhere';
    final to = (queryTo?.isNotEmpty ?? false) ? queryTo! : 'Anywhere';
    final kindLabel = _isInstantMode
        ? switch (_instantVehicleSub) {
            'car' => 'instant cars',
            'bike' => 'instant bikes',
            _ => 'instant rides',
          }
        : switch (_vehicleFilter) {
            'bike' => 'bikes',
            'car' => 'cars',
            _ => 'rides',
          };

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$from → $to',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            Text(
              '${rides.length} $kindLabel · ${widget.passengers} pax',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.muted,
                  ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Create ride alert',
            onPressed: _createAlert,
            icon: const Icon(Icons.notifications_active_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          if (widget.recurringHint)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.lime.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Showing commute matches · Recurring Mon–Fri preferred',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
            ),
          if (_isInstantMode)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFF0B1220),
                          Color(0xFF152238),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                      border: Border.all(
                        color: AppColors.lime.withValues(alpha: 0.65),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.lime.withValues(alpha: 0.22),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.bolt_rounded,
                          size: 16,
                          color: AppColors.lime,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Instant Rides',
                          style:
                              Theme.of(context).textTheme.labelMedium?.copyWith(
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.lime,
                                  ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Car + Bike · book instantly',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: AppColors.muted,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                if (_isInstantMode) ...[
                  _FilterChip(
                    label: 'All',
                    selected: _instantVehicleSub == 'all',
                    icon: Icons.apps_rounded,
                    onTap: () => setState(() => _instantVehicleSub = 'all'),
                  ),
                  _FilterChip(
                    label: 'Car',
                    selected: _instantVehicleSub == 'car',
                    icon: Icons.directions_car_filled_rounded,
                    onTap: () => setState(() => _instantVehicleSub = 'car'),
                  ),
                  _FilterChip(
                    label: 'Bike',
                    selected: _instantVehicleSub == 'bike',
                    icon: Icons.two_wheeler_rounded,
                    onTap: () => setState(() => _instantVehicleSub = 'bike'),
                  ),
                  _FilterChip(
                    label: 'Exit Instant',
                    selected: false,
                    icon: Icons.close_rounded,
                    onTap: () {
                      setState(() {
                        _vehicleFilter = 'all';
                        _instantBook = false;
                        _instantVehicleSub = 'all';
                      });
                      appState.setVehicleFilter('all');
                    },
                  ),
                ] else ...[
                  _FilterChip(
                    label: 'All',
                    selected: _vehicleFilter == 'all',
                    icon: Icons.apps_rounded,
                    onTap: () {
                      setState(() => _vehicleFilter = 'all');
                      appState.setVehicleFilter('all');
                    },
                  ),
                  _FilterChip(
                    label: 'Car',
                    selected: _vehicleFilter == 'car',
                    icon: Icons.directions_car_filled_rounded,
                    onTap: () {
                      setState(() => _vehicleFilter = 'car');
                      appState.setVehicleFilter('car');
                    },
                  ),
                  _FilterChip(
                    label: 'Bike',
                    selected: _vehicleFilter == 'bike',
                    icon: Icons.two_wheeler_rounded,
                    onTap: () {
                      setState(() => _vehicleFilter = 'bike');
                      appState.setVehicleFilter('bike');
                    },
                  ),
                  _FilterChip(
                    label: 'Instant',
                    selected: false,
                    icon: Icons.bolt_rounded,
                    onTap: () {
                      setState(() {
                        _vehicleFilter = 'instant';
                        _instantBook = true;
                        _instantVehicleSub = 'all';
                      });
                      appState.setVehicleFilter('instant');
                    },
                  ),
                ],
                _FilterChip(
                  label: 'Verified Only',
                  selected: _verified,
                  icon: Icons.verified_rounded,
                  onTap: () => setState(() => _verified = !_verified),
                ),
                _FilterChip(
                  label: 'Same Gender / Women',
                  selected: _womenOnly,
                  icon: Icons.favorite_rounded,
                  accent: AppColors.womenOnly,
                  onTap: () => setState(() => _womenOnly = !_womenOnly),
                ),
                _FilterChip(
                  label: 'Same Company',
                  selected: _sameCompany,
                  icon: Icons.business_rounded,
                  onTap: () => setState(() => _sameCompany = !_sameCompany),
                ),
                _FilterChip(
                  label: 'Auto-Match',
                  selected: appState.autoMatchEnabled,
                  icon: Icons.auto_awesome_rounded,
                  onTap: () {
                    final next = !appState.autoMatchEnabled;
                    appState.setAutoMatch(next);
                    if (!mounted) return;
                    if (next) {
                      final pass = appState.autoMatchBestRide(
                        from: widget.initialFrom,
                        to: widget.initialTo,
                        date: widget.initialDate,
                        passengers: widget.passengers,
                      );
                      if (!mounted) return;
                      if (pass != null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            behavior: SnackBarBehavior.floating,
                            backgroundColor: AppColors.charcoal,
                            content: Text(
                              'Auto-Match booked · OTP ${pass.rideStartOtp}',
                              style: const TextStyle(
                                color: AppColors.lime,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        );
                        Navigator.of(context).pop();
                        appState.setShellIndex(2);
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('No instant Auto-Match yet.'),
                          ),
                        );
                      }
                    }
                    setState(() {});
                  },
                ),
                _FilterChip(
                  label: 'Best Match',
                  selected: _sortByMatch,
                  icon: Icons.percent_rounded,
                  onTap: () => setState(() {
                    _sortByMatch = !_sortByMatch;
                    if (_sortByMatch) _lowestPrice = false;
                  }),
                ),
                _FilterChip(
                  label: 'Lowest Price',
                  selected: _lowestPrice,
                  onTap: () => setState(() {
                    _lowestPrice = !_lowestPrice;
                    if (_lowestPrice) _sortByMatch = false;
                  }),
                ),
                if (!_isInstantMode)
                  _FilterChip(
                    label: 'Instant Book',
                    selected: _instantBook,
                    icon: Icons.bolt_rounded,
                    onTap: () => setState(() => _instantBook = !_instantBook),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: rides.isEmpty
                ? _EmptyResults(
                    onAlert: _createAlert,
                    initialFrom: widget.initialFrom,
                    initialTo: widget.initialTo,
                    initialDate: widget.initialDate,
                    passengers: widget.passengers,
                    vehicleFilter: _vehicleFilter,
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                    physics: const BouncingScrollPhysics(),
                    itemCount: rides.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 14),
                    itemBuilder: (context, index) {
                      final ride = rides[index];
                      return _RideCard(
                        ride: ride,
                        onTap: () => showRideDetailSheet(context, ride),
                      )
                          .animate(delay: (70 * index).ms)
                          .fadeIn(duration: 380.ms)
                          .slideY(
                            begin: 0.12,
                            curve: Curves.easeOutCubic,
                          );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.accent,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final bg = selected ? (accent ?? AppColors.lime) : AppColors.card;
    final fg = selected && accent != null
        ? Colors.white
        : AppColors.charcoal;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              boxShadow: selected ? AppShadows.soft : null,
              border: Border.all(
                color: selected ? Colors.transparent : AppColors.softGray,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 16, color: fg),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: fg,
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RideCard extends StatelessWidget {
  const _RideCard({required this.ride, required this.onTap});

  final RideModel ride;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final timeFmt = DateFormat('h:mm a');

    return Tilt3DCard(
      onTap: onTap,
      maxTilt: 0.14,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppColors.lime,
                          AppColors.lime.withValues(alpha: 0.55),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      ride.driverInitials,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w900,
                            color: AppColors.charcoal,
                          ),
                    ),
                  ),
                  Positioned(
                    right: -4,
                    bottom: -4,
                    child: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: AppColors.charcoal,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.card, width: 1.5),
                      ),
                      child: Icon(
                        ride.isBike
                            ? Icons.two_wheeler_rounded
                            : Icons.directions_car_filled_rounded,
                        size: 12,
                        color: AppColors.lime,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            ride.driverName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ),
                        if (ride.publishedByMe) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.lime.withValues(alpha: 0.25),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: AppColors.lime.withValues(alpha: 0.7),
                              ),
                            ),
                            child: Text(
                              'Your ride',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.charcoal,
                                  ),
                            ),
                          ),
                        ],
                        if (ride.isVerified) ...[
                          const SizedBox(width: 4),
                          const Icon(Icons.verified_rounded,
                              size: 16, color: AppColors.verified),
                        ],
                        if (ride.womenOnly) ...[
                          const SizedBox(width: 4),
                          const Icon(Icons.favorite_rounded,
                              size: 15, color: AppColors.womenOnly),
                        ],
                      ],
                    ),
                    Text(
                      '★ ${ride.rating.toStringAsFixed(1)} · ${ride.carModel}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.muted,
                          ),
                    ),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        if (ride.corporateVerified && ride.companyName != null)
                          Text(
                            'Corporate Verified • ${ride.companyName}',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  color: AppColors.verified,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        if (ride.dlRcVerified)
                          Text(
                            'DL & RC Verified',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  color: AppColors.success,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 32,
                          minHeight: 32,
                        ),
                        onPressed: () {
                          context.read<AppState>().toggleFavoriteDriver(ride);
                        },
                        icon: Icon(
                          context.watch<AppState>().isFavoriteDriver(
                                    ride.driverName,
                                  )
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          size: 18,
                          color: AppColors.womenOnly,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.lime,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${ride.matchPercent}% Match',
                          style:
                              Theme.of(context).textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.charcoal,
                                  ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '₹${ride.priceInr}',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                  ),
                  Text(
                    '(${ride.pricePoints} Points)',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.muted,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: 6),
                  VehicleTypeBadge(ride: ride, compact: true),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(Icons.directions_walk_rounded,
                  size: 14, color: AppColors.muted),
              const SizedBox(width: 4),
              Text(
                '${ride.walkingDistanceM}m away',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppColors.muted,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: ride.instantBook
                      ? AppColors.charcoal
                      : AppColors.warning.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  ride.instantBook ? 'Instant Book' : 'Approval Needed',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: ride.instantBook
                            ? AppColors.lime
                            : AppColors.warning,
                      ),
                ),
              ),
              if (ride.isRecurring) ...[
                const SizedBox(width: 8),
                Icon(Icons.repeat_rounded, size: 14, color: AppColors.muted),
              ],
            ],
          ),
          if (ride.stopovers.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              ride.stopoversLabel,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.muted,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              if (ride.prefersMusic)
                const Padding(
                  padding: EdgeInsets.only(right: 8),
                  child: Icon(Icons.music_note_rounded, size: 16),
                ),
              if (ride.noSmoking)
                const Padding(
                  padding: EdgeInsets.only(right: 8),
                  child: Icon(Icons.smoke_free_rounded, size: 16),
                ),
              if (ride.petsAllowed)
                const Padding(
                  padding: EdgeInsets.only(right: 8),
                  child: Icon(Icons.pets_rounded, size: 16),
                ),
              if (ride.acOn)
                const Padding(
                  padding: EdgeInsets.only(right: 8),
                  child: Icon(Icons.ac_unit_rounded, size: 16),
                ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Luggage ${ride.luggageSize}',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      timeFmt.format(ride.departureTime),
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    Text(
                      ride.fromCity,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.muted,
                          ),
                    ),
                  ],
                ),
              ),
              Column(
                children: [
                  Text(
                    ride.durationLabel,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.muted,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    width: 72,
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.lime,
                            shape: BoxShape.circle,
                          ),
                        ),
                        Expanded(
                          child: Container(
                            height: 2,
                            color: AppColors.softGray,
                          ),
                        ),
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.charcoal,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      ride.toCity,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    Text(
                      '${ride.seatsAvailable}/${ride.seatsTotal} left',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.muted,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (ride.isBike && ride.helmetProvided)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.lime.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.lime.withValues(alpha: 0.6),
                    ),
                  ),
                  child: Text(
                    'Extra Helmet',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppColors.charcoal,
                        ),
                  ),
                ),
              ...ride.vibeTags.take(ride.isBike ? 2 : 3).map(
                    (tag) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        tag,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.charcoal,
                            ),
                      ),
                    ),
                  ),
              if (ride.instantBook)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.charcoal,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '⚡ Instant',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.lime,
                        ),
                  ),
                ),
              if (!ride.isBike)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.softGray,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${ride.seatsAvailable} seats left',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyResults extends StatelessWidget {
  const _EmptyResults({
    required this.onAlert,
    this.initialFrom,
    this.initialTo,
    this.initialDate,
    this.passengers = 1,
    this.vehicleFilter = 'all',
  });

  final VoidCallback onAlert;
  final String? initialFrom;
  final String? initialTo;
  final DateTime? initialDate;
  final int passengers;
  final String vehicleFilter;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search_off_rounded,
                size: 56, color: AppColors.muted.withValues(alpha: 0.5)),
            const SizedBox(height: 12),
            Text(
              'No rides yet for this search',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              'Post a Ride Request so drivers can invite you, or create an alert.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.muted,
                  ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {
                final state = context.read<AppState>();
                showRideRequestSheet(
                  context: context,
                  initialFrom: initialFrom ?? state.searchFrom,
                  initialTo: initialTo ?? state.searchTo,
                  initialDate: initialDate ?? state.searchDate,
                  initialSeats: passengers,
                  initialVehiclePref:
                      vehicleFilter == 'instant' ? 'all' : vehicleFilter,
                );
              },
              icon: const Icon(Icons.campaign_rounded, size: 18),
              label: const Text('Post a Ride Request'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: onAlert,
              icon: const Icon(Icons.notifications_active_rounded, size: 18),
              label: const Text('Create ride alert'),
            ),
          ],
        ),
      ),
    );
  }
}
