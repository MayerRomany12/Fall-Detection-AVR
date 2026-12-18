import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../models/fall_event_model.dart';
import '../../../widgets/healthcare_card.dart';
import '../../alerts/widgets/alert_card.dart';

// Reference-matched timeline entry: vertical slate track + colored circular node
// paired with a crisp white rounded Fall Detected card and status pill.
class HistoryCard extends StatelessWidget {
  const HistoryCard({
    super.key,
    required this.event,
    required this.onTap,
    this.isFirst = false,
    this.isLast = false,
  });

  final FallEventModel event;
  final VoidCallback onTap;
  final bool isFirst;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final bool needsAttention = event.status == FallEventStatus.needsAttention;
    final Color nodeColor =
        needsAttention ? AppColors.danger : AppColors.primaryBlue;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SizedBox(
            width: 22,
            child: Column(
              children: <Widget>[
                Container(
                  width: 2,
                  height: 24,
                  color: isFirst
                      ? AppColors.transparent
                      : AppColors.neutral.withValues(alpha: 0.35),
                ),
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: nodeColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.surface, width: 2.5),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: nodeColor.withValues(alpha: 0.28),
                        blurRadius: 5,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Container(
                    width: 2,
                    color: isLast
                        ? AppColors.transparent
                        : AppColors.neutral.withValues(alpha: 0.35),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: HealthcareCard(
                borderRadius: AppConstants.radiusLarge,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
                onTap: onTap,
                child: Row(
                  children: <Widget>[
                    const Icon(
                      Icons.warning_rounded,
                      color: AppColors.danger,
                      size: 26,
                    ),
                    const SizedBox(width: 10),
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
                              fontSize: 15,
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
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 128),
                      child: FallEventStatusBadge(status: event.status),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
