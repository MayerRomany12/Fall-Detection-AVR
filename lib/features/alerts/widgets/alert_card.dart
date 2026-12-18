import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../models/fall_event_model.dart';
import '../../../widgets/healthcare_card.dart';

// Reusable emergency status pill shared across Alerts, Alert Details, and History.
class FallEventStatusBadge extends StatelessWidget {
  const FallEventStatusBadge({
    super.key,
    required this.status,
  });

  final FallEventStatus status;

  @override
  Widget build(BuildContext context) {
    final bool needsAttention = status == FallEventStatus.needsAttention;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: needsAttention
            ? AppColors.danger.withValues(alpha: 0.88)
            : AppColors.primaryBlue.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppConstants.radiusPill),
      ),
      child: Text(
        status.label,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: needsAttention ? AppColors.white : AppColors.primaryBlue,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.1,
        ),
      ),
    );
  }
}

// Reference-matched soft pink-coral Fall Detected alert card with warning triangle,
// date & time line, Needs Attention badge, and chevron affordance.
class AlertCard extends StatelessWidget {
  const AlertCard({
    super.key,
    required this.event,
    required this.onTap,
  });

  final FallEventModel event;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return HealthcareCard(
      borderRadius: AppConstants.radiusLarge,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      gradient: const LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: <Color>[
          Color(0xFFFFF5F6),
          Color(0xFFFDE3E6),
        ],
      ),
      borderColor: AppColors.danger.withValues(alpha: 0.24),
      onTap: onTap,
      child: Row(
        children: <Widget>[
          const Icon(
            Icons.warning_rounded,
            color: AppColors.danger,
            size: 28,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  event.eventType,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall?.copyWith(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w800,
                    fontSize: 15.5,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  DateFormatter.formatDateTime(event.timestamp),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.secondaryText,
                    fontWeight: FontWeight.w500,
                    fontSize: 12.2,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 132),
            child: FallEventStatusBadge(status: event.status),
          ),
          const SizedBox(width: 4),
          const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.secondaryText,
            size: 20,
          ),
        ],
      ),
    );
  }
}
