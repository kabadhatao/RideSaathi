import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/ride_model.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

Future<bool> showAcceptRideRequestSheet(
  BuildContext context, {
  required RideRequest request,
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _AcceptRideRequestSheet(request: request),
  );
  return result == true;
}

const _fallbackGarage = [
  GarageVehicle(
    id: 'gv1',
    type: 'car',
    model: 'Swift Dzire',
    color: 'Pearl White',
    plate: 'DL 8C AA 2190',
  ),
  GarageVehicle(
    id: 'gv2',
    type: 'bike',
    model: 'Royal Enfield Classic 350',
    color: 'Desert Storm',
    plate: 'DL 6S BK 2145',
    helmetProvided: true,
  ),
];

class _AcceptRideRequestSheet extends StatefulWidget {
  const _AcceptRideRequestSheet({required this.request});

  final RideRequest request;

  @override
  State<_AcceptRideRequestSheet> createState() =>
      _AcceptRideRequestSheetState();
}

class _AcceptRideRequestSheetState extends State<_AcceptRideRequestSheet> {
  late final TextEditingController _fare;
  late final TextEditingController _time;
  String? _selectedVehicleId;
  String? _error;

  @override
  void initState() {
    super.initState();
    final req = widget.request;
    _fare = TextEditingController(
      text: (req.maxBudget ?? 149).toString(),
    );
    _time = TextEditingController(
      text: AppState.defaultPickupLabelForWindow(req.timeWindow),
    );
  }

  @override
  void dispose() {
    _fare.dispose();
    _time.dispose();
    super.dispose();
  }

  List<GarageVehicle> _eligibleVehicles(AppState state) {
    final garage = state.garageVehicles;
    final pref = widget.request.vehiclePref.trim().toLowerCase();
    final filtered = garage.where((v) {
      if (pref == 'car') return v.type == 'car';
      if (pref == 'bike') return v.type == 'bike';
      return true;
    }).toList();
    if (filtered.isNotEmpty) return filtered;
    if (garage.isNotEmpty) return List<GarageVehicle>.from(garage);
    final fallbackFiltered = _fallbackGarage.where((v) {
      if (pref == 'car') return v.type == 'car';
      if (pref == 'bike') return v.type == 'bike';
      return true;
    }).toList();
    return fallbackFiltered.isNotEmpty
        ? fallbackFiltered
        : List<GarageVehicle>.from(_fallbackGarage);
  }

  void _confirm(AppState state, List<GarageVehicle> vehicles) {
    GarageVehicle? selected;
    for (final v in vehicles) {
      if (v.id == _selectedVehicleId) {
        selected = v;
        break;
      }
    }
    selected ??= vehicles.isNotEmpty ? vehicles.first : null;
    if (selected == null) {
      setState(() => _error = 'Add a vehicle in My Garage first.');
      return;
    }
    final fareRaw = _fare.text.trim().replaceAll(RegExp(r'[^0-9]'), '');
    final fare = int.tryParse(fareRaw);
    if (fare == null || fare < 1) {
      setState(() => _error = 'Enter a valid per-seat fare.');
      return;
    }
    final time = _time.text.trim();
    if (time.isEmpty) {
      setState(() => _error = 'Enter a pickup time.');
      return;
    }

    state.acceptRideRequest(
      widget.request.id,
      vehicleName: selected.model,
      vehicleType: selected.type,
      fare: fare,
      time: time,
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final vehicles = _eligibleVehicles(state);
    final selectedId = _selectedVehicleId ??
        (vehicles.isNotEmpty ? vehicles.first.id : null);
    final req = widget.request;
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    final dateLabel = DateFormat('EEE, d MMM').format(req.date);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        margin: const EdgeInsets.all(12),
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(AppRadii.xxl),
          boxShadow: AppShadows.lift,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.softGray,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(20, 14, 20, 12 + safeBottom),
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Accept ride request',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${req.fromCity} → ${req.toCity}',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    Text(
                      '$dateLabel · ${req.timeWindowLabel}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.muted,
                          ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Your vehicle',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 8),
                    if (vehicles.isEmpty)
                      Text(
                        'No vehicles in My Garage yet.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.muted,
                            ),
                      )
                    else
                      ...vehicles.map((v) {
                        final selected = v.id == selectedId;
                        final typeLabel = v.type == 'bike' ? 'Bike' : 'Car';
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Material(
                            color: selected
                                ? AppColors.charcoal
                                : AppColors.background,
                            borderRadius: BorderRadius.circular(16),
                            child: InkWell(
                              onTap: () =>
                                  setState(() => _selectedVehicleId = v.id),
                              borderRadius: BorderRadius.circular(16),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: selected
                                        ? AppColors.lime
                                        : AppColors.softGray,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      v.type == 'bike'
                                          ? Icons.two_wheeler_rounded
                                          : Icons.directions_car_filled_rounded,
                                      color: selected
                                          ? AppColors.lime
                                          : AppColors.charcoal,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        '${v.model} · $typeLabel',
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                              color: selected
                                                  ? AppColors.lime
                                                  : AppColors.charcoal,
                                            ),
                                      ),
                                    ),
                                    if (selected)
                                      const Icon(
                                        Icons.check_circle_rounded,
                                        color: AppColors.lime,
                                        size: 20,
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    const SizedBox(height: 12),
                    Text(
                      'Fare per seat (₹)',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _fare,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      decoration: InputDecoration(
                        hintText: 'e.g. 200',
                        prefixText: '₹ ',
                        filled: true,
                        fillColor: AppColors.background,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Pickup time',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _time,
                      textCapitalization: TextCapitalization.characters,
                      decoration: InputDecoration(
                        hintText: 'e.g. 6:30 PM',
                        filled: true,
                        fillColor: AppColors.background,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        _error!,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: const Color(0xFFDC2626),
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 52,
                      child: ElevatedButton(
                        onPressed: () {
                          setState(() => _error = null);
                          _confirm(state, vehicles);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.charcoal,
                          foregroundColor: AppColors.lime,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(
                          'Confirm & Accept Ride',
                          style:
                              Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.lime,
                                  ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: Text(
                        'Cancel',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.muted,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
