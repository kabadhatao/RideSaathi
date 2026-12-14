import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/app_feedback.dart';
import 'location_autocomplete_field.dart';

Future<void> showRideRequestSheet({
  required BuildContext context,
  String? initialFrom,
  String? initialTo,
  DateTime? initialDate,
  int initialSeats = 1,
  String? initialVehiclePref,
}) async {
  if (!context.mounted) return;
  final posted = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) {
      return _RideRequestSheetBody(
        initialFrom: initialFrom ?? '',
        initialTo: initialTo ?? '',
        initialDate: initialDate ?? DateTime.now(),
        initialSeats: initialSeats.clamp(1, 6),
        initialVehiclePref: initialVehiclePref ?? 'all',
      );
    },
  );
  if (posted == true && context.mounted) {
    showAppSnack(
      context,
      'Ride request posted! Drivers on this route will be notified.',
    );
  }
}

class _RideRequestSheetBody extends StatefulWidget {
  const _RideRequestSheetBody({
    required this.initialFrom,
    required this.initialTo,
    required this.initialDate,
    required this.initialSeats,
    required this.initialVehiclePref,
  });

  final String initialFrom;
  final String initialTo;
  final DateTime initialDate;
  final int initialSeats;
  final String initialVehiclePref;

  @override
  State<_RideRequestSheetBody> createState() => _RideRequestSheetBodyState();
}

class _RideRequestSheetBodyState extends State<_RideRequestSheetBody> {
  late final TextEditingController _from;
  late final TextEditingController _to;
  late final TextEditingController _budget;
  late final TextEditingController _note;
  late DateTime _date;
  late int _seats;
  late String _vehiclePref;
  late String _timeWindow;
  String? _error;

  static const _vehicleOptions = [
    ('all', 'All', Icons.apps_rounded),
    ('car', 'Car', Icons.directions_car_filled_rounded),
    ('bike', 'Bike', Icons.two_wheeler_rounded),
  ];

  static const _timeOptions = [
    ('flexible', 'Flexible'),
    ('morning', 'Morning (6 AM–12 PM)'),
    ('afternoon', 'Afternoon (12–5 PM)'),
    ('evening', 'Evening (5–10 PM)'),
  ];

  @override
  void initState() {
    super.initState();
    _from = TextEditingController(text: widget.initialFrom);
    _to = TextEditingController(text: widget.initialTo);
    _budget = TextEditingController();
    _note = TextEditingController();
    _date = widget.initialDate;
    _seats = widget.initialSeats;
    _vehiclePref = widget.initialVehiclePref;
    if (_vehiclePref != 'all' &&
        _vehiclePref != 'car' &&
        _vehiclePref != 'bike') {
      _vehiclePref = 'all';
    }
    _timeWindow = 'flexible';
  }

  @override
  void dispose() {
    _from.dispose();
    _to.dispose();
    _budget.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now().subtract(const Duration(days: 0)),
      lastDate: DateTime.now().add(const Duration(days: 90)),
    );
    if (!mounted || picked == null) return;
    setState(() => _date = picked);
  }

  void _broadcast() {
    final from = _from.text.trim();
    final to = _to.text.trim();
    if (from.isEmpty || to.isEmpty) {
      setState(() => _error = 'Enter both Leaving from and Going to.');
      return;
    }
    final budgetRaw = _budget.text.trim().replaceAll(RegExp(r'[^0-9]'), '');
    final budget = budgetRaw.isEmpty ? null : int.tryParse(budgetRaw);

    context.read<AppState>().addRideRequest(
          fromCity: from,
          toCity: to,
          date: _date,
          seats: _seats,
          timeWindow: _timeWindow,
          vehiclePref: _vehiclePref,
          maxBudget: budget,
          note: _note.text,
        );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    final dateLabel = DateFormat('EEE, d MMM').format(_date);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        margin: const EdgeInsets.all(12),
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.92,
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Post a Ride Request',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.3,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Broadcast what you need — drivers on this route can invite you.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.muted,
                          ),
                    ),
                    const SizedBox(height: 18),
                    _FieldLabel('Leaving from'),
                    const SizedBox(height: 6),
                    _LocationBox(
                      child: LocationAutocompleteField(
                        controller: _from,
                        hintText: 'Leaving from…',
                        enableCurrentLocation: true,
                        filledStyle: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _FieldLabel('Going to'),
                    const SizedBox(height: 6),
                    _LocationBox(
                      child: LocationAutocompleteField(
                        controller: _to,
                        hintText: 'Going to…',
                        filledStyle: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _FieldLabel('Date'),
                              const SizedBox(height: 6),
                              _ChipButton(
                                icon: Icons.calendar_today_rounded,
                                label: dateLabel,
                                onTap: _pickDate,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _FieldLabel('Seats needed'),
                              const SizedBox(height: 6),
                              _SeatsStepper(
                                seats: _seats,
                                maxSeats: _vehiclePref == 'bike' ? 1 : 6,
                                onChanged: (v) => setState(() => _seats = v),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _FieldLabel('Vehicle preference'),
                    const SizedBox(height: 8),
                    Row(
                      children: _vehicleOptions.map((opt) {
                        final selected = _vehiclePref == opt.$1;
                        return Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                              right: opt.$1 == 'bike' ? 0 : 8,
                            ),
                            child: _SelectPill(
                              selected: selected,
                              icon: opt.$3,
                              label: opt.$2,
                              onTap: () {
                                setState(() {
                                  _vehiclePref = opt.$1;
                                  if (_vehiclePref == 'bike' && _seats > 1) {
                                    _seats = 1;
                                  }
                                });
                              },
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    _FieldLabel('Preferred time'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _timeOptions.map((opt) {
                        final selected = _timeWindow == opt.$1;
                        return _SelectPill(
                          selected: selected,
                          label: opt.$2,
                          compact: true,
                          onTap: () => setState(() => _timeWindow = opt.$1),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    _FieldLabel('Max budget per seat (₹) · optional'),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _budget,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        hintText: 'e.g. 450',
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
                    _FieldLabel('Short note · optional'),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _note,
                      maxLines: 2,
                      decoration: InputDecoration(
                        hintText: '1 trolley bag, flexible pickup near metro',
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
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: const Color(0xFFDC2626),
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _broadcast,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.charcoal,
                          foregroundColor: AppColors.lime,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: const Text(
                          'Broadcast Ride Request',
                          style: TextStyle(fontWeight: FontWeight.w900),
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

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w800,
            color: AppColors.charcoal,
          ),
    );
  }
}

class _LocationBox extends StatelessWidget {
  const _LocationBox({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: child,
    );
  }
}

class _ChipButton extends StatelessWidget {
  const _ChipButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          child: Row(
            children: [
              Icon(icon, size: 16, color: AppColors.charcoal),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SeatsStepper extends StatelessWidget {
  const _SeatsStepper({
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            onPressed: seats <= 1 ? null : () => onChanged(seats - 1),
            icon: const Icon(Icons.remove_rounded, size: 18),
            visualDensity: VisualDensity.compact,
          ),
          Text(
            '$seats',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
          ),
          IconButton(
            onPressed: seats >= maxSeats ? null : () => onChanged(seats + 1),
            icon: const Icon(Icons.add_rounded, size: 18),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}

class _SelectPill extends StatelessWidget {
  const _SelectPill({
    required this.selected,
    required this.label,
    required this.onTap,
    this.icon,
    this.compact = false,
  });

  final bool selected;
  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.charcoal : AppColors.background,
      borderRadius: BorderRadius.circular(AppRadii.pill),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 12 : 10,
            vertical: compact ? 10 : 12,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 14,
                  color: selected ? AppColors.lime : AppColors.muted,
                ),
                const SizedBox(width: 4),
              ],
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: selected ? AppColors.lime : AppColors.muted,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
