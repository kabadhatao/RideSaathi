import 'package:material_ui/material_ui.dart';

import '../models/ride_model.dart';
import '../theme/app_theme.dart';


/// Prominent Car / Bike pill for search + Your rides cards.
class VehicleTypeBadge extends StatelessWidget {
  const VehicleTypeBadge({super.key, required this.ride, this.compact = false});

  final RideModel ride;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final isBike = ride.vehicleType.toLowerCase() == 'bike';
    final bg = isBike
        ? AppColors.charcoal
        : AppColors.lime.withValues(alpha: 0.28);
    final fg = isBike ? AppColors.lime : AppColors.charcoal;
    final icon = isBike
        ? Icons.two_wheeler_rounded
        : Icons.directions_car_filled_rounded;
    final label = isBike ? 'Bike' : 'Car';

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 4 : 5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(
          color: isBike
              ? AppColors.lime.withValues(alpha: 0.5)
              : AppColors.lime.withValues(alpha: 0.7),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: compact ? 13 : 14, color: fg),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: fg,
                  letterSpacing: 0.2,
                ),
          ),
        ],
      ),
    );
  }
}
