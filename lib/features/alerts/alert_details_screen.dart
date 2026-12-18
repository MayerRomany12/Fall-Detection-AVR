import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_strings.dart';
import '../../core/utils/date_formatter.dart';
import '../../data/dummy_data.dart';
import '../../models/fall_event_model.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/healthcare_card.dart';

// Reference-matched Alert Details screen with Navy curved header, crimson Fall Detected
// banner, white structured info & sensor card, safety callout banner, and primary action button.
class AlertDetailsScreen extends StatefulWidget {
  const AlertDetailsScreen({
    super.key,
    required this.event,
    this.onMarkReviewed,
  });

  final FallEventModel event;
  final Future<void> Function(FallEventModel event)? onMarkReviewed;

  @override
  State<AlertDetailsScreen> createState() => _AlertDetailsScreenState();
}

class _AlertDetailsScreenState extends State<AlertDetailsScreen> {
  late FallEventStatus _status;
  bool _isUpdating = false;

  @override
  void initState() {
    super.initState();
    _status = widget.event.status;
  }

  Future<void> _handleAction() async {
    if (_isUpdating) {
      return;
    }

    if (_status == FallEventStatus.needsAttention) {
      final Future<void> Function(FallEventModel event)? handler =
          widget.onMarkReviewed;

      if (handler != null) {
        setState(() {
          _isUpdating = true;
        });
        try {
          await handler(widget.event);
        } catch (error) {
          if (!mounted) {
            return;
          }
          setState(() {
            _isUpdating = false;
          });
          final String msg =
              error.toString().replaceFirst('Exception: ', '').trim();
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(
                  msg.isEmpty ? 'Unable to update alert status.' : msg,
                ),
                behavior: SnackBarBehavior.floating,
              ),
            );
          return;
        }
      } else {
        DummyData.store.markFallEventReviewed(widget.event.id);
      }

      if (!mounted) {
        return;
      }
      setState(() {
        _isUpdating = false;
        _status = FallEventStatus.reviewed;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(AppStrings.alertMarkedReviewedNotice),
            behavior: SnackBarBehavior.floating,
          ),
        );
      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      }
      return;
    }

    Navigator.maybePop(context);
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final bool needsAttention = _status == FallEventStatus.needsAttention;
    final FallSensorSnapshot? sensorData = widget.event.sensorData;

    return Scaffold(
      body: LightWaveBackdrop(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: AppConstants.paddingLarge),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const NavyCurvedHeader(
                title: AppStrings.alertDetailsTitle,
                bottomPadding: 18,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.paddingMedium,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        _EmergencyHeroBanner(
                          eventType: widget.event.eventType,
                          statusLabel: _status.label,
                          needsAttention: needsAttention,
                        ),
                        const SizedBox(height: AppConstants.paddingMedium),
                        HealthcareCard(
                          borderRadius: AppConstants.radiusXLarge,
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              _DetailItemRow(
                                icon: Icons.calendar_today_rounded,
                                iconColor: AppColors.primaryBlue,
                                iconBackground: AppColors.primaryBlue
                                    .withValues(alpha: 0.10),
                                label: AppStrings.dateAndTimeLabel,
                                value: DateFormatter.formatDateTime(
                                  widget.event.timestamp,
                                ),
                              ),
                              const Divider(height: 24, color: AppColors.border),
                              _DetailItemRow(
                                icon: Icons.watch_outlined,
                                iconColor: AppColors.navy,
                                iconBackground:
                                    AppColors.navy.withValues(alpha: 0.08),
                                label: AppStrings.deviceInformationLabel,
                                value: widget.event.deviceInfo,
                              ),
                              const Divider(height: 24, color: AppColors.border),
                              _SensorDataSection(sensorData: sensorData),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppConstants.paddingMedium),
                        HealthcareCard(
                          borderRadius: AppConstants.radiusLarge,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                          gradient: needsAttention
                              ? const LinearGradient(
                                  begin: Alignment.centerLeft,
                                  end: Alignment.centerRight,
                                  colors: <Color>[
                                    Color(0xFFFFF5F6),
                                    Color(0xFFFDE3E6),
                                  ],
                                )
                              : const LinearGradient(
                                  begin: Alignment.centerLeft,
                                  end: Alignment.centerRight,
                                  colors: <Color>[
                                    AppColors.surface,
                                    AppColors.successBackground,
                                  ],
                                ),
                          borderColor: needsAttention
                              ? AppColors.danger.withValues(alpha: 0.24)
                              : AppColors.success.withValues(alpha: 0.28),
                          child: Row(
                            children: <Widget>[
                              Icon(
                                needsAttention
                                    ? Icons.error_rounded
                                    : Icons.check_circle_rounded,
                                color: needsAttention
                                    ? AppColors.danger
                                    : AppColors.success,
                                size: 28,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  needsAttention
                                      ? AppStrings.alertWarningBannerMessage
                                      : AppStrings.alertMarkedReviewedNotice,
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: AppColors.navy,
                                    fontWeight: FontWeight.w700,
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        CustomButton(
                          label: needsAttention
                              ? AppStrings.markAsReviewed
                              : AppStrings.backAction,
                          isLoading: _isUpdating,
                          onPressed: _isUpdating ? null : _handleAction,
                        ),
                      ],
                    ),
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

class _EmergencyHeroBanner extends StatelessWidget {
  const _EmergencyHeroBanner({
    required this.eventType,
    required this.statusLabel,
    required this.needsAttention,
  });

  final String eventType;
  final String statusLabel;
  final bool needsAttention;

  @override
  Widget build(BuildContext context) {
    final List<Color> gradientColors = needsAttention
        ? const <Color>[Color(0xFFB51D25), AppColors.danger]
        : const <Color>[AppColors.navy, AppColors.primaryBlue];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradientColors,
        ),
        borderRadius: BorderRadius.circular(AppConstants.radiusXLarge),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: (needsAttention ? AppColors.danger : AppColors.navy)
                .withValues(alpha: 0.28),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 66,
            height: 66,
            decoration: BoxDecoration(
              color: AppColors.white.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: Icon(
              needsAttention
                  ? Icons.warning_amber_rounded
                  : Icons.verified_user_outlined,
              color: AppColors.white,
              size: 38,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  eventType,
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.white.withValues(alpha: 0.24),
                    borderRadius:
                        BorderRadius.circular(AppConstants.radiusPill),
                    border: Border.all(
                      color: AppColors.white.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    statusLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.white,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailItemRow extends StatelessWidget {
  const _DetailItemRow({
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: iconBackground,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, color: iconColor, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                label,
                style: textTheme.titleSmall?.copyWith(
                  color: AppColors.navy,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.secondaryText,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SensorDataSection extends StatelessWidget {
  const _SensorDataSection({required this.sensorData});

  final FallSensorSnapshot? sensorData;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final FallSensorSnapshot? data = sensorData;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.teal.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(
                Icons.sensors_rounded,
                color: AppColors.teal,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                AppStrings.sensorDataAtEventLabel,
                style: textTheme.titleSmall?.copyWith(
                  color: AppColors.navy,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (data != null) ...<Widget>[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  data.sensorName,
                  style: const TextStyle(
                    color: AppColors.primaryBlue,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        if (data == null)
          Padding(
            padding: const EdgeInsets.only(left: 50),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.neutralBackground,
                borderRadius: BorderRadius.circular(AppConstants.radiusMedium),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                AppStrings.sensorDataUnavailableAtEvent,
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.secondaryText,
                  height: 1.4,
                ),
              ),
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.only(left: 50),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _SensorAxisLine(
                  axisLetter: 'X',
                  axisColor: AppColors.primaryBlue,
                  valueText: data.x.toStringAsFixed(2),
                ),
                const SizedBox(height: 6),
                _SensorAxisLine(
                  axisLetter: 'Y',
                  axisColor: AppColors.teal,
                  valueText: data.y.toStringAsFixed(2),
                ),
                const SizedBox(height: 6),
                _SensorAxisLine(
                  axisLetter: 'Z',
                  axisColor: AppColors.warning,
                  valueText: data.z.toStringAsFixed(2),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _SensorAxisLine extends StatelessWidget {
  const _SensorAxisLine({
    required this.axisLetter,
    required this.axisColor,
    required this.valueText,
  });

  final String axisLetter;
  final Color axisColor;
  final String valueText;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      children: <Widget>[
        Text.rich(
          TextSpan(
            children: <InlineSpan>[
              TextSpan(
                text: axisLetter,
                style: TextStyle(
                  color: axisColor,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const TextSpan(
                text: '-Axis:',
                style: TextStyle(
                  color: AppColors.navy,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        Text(
          valueText,
          style: const TextStyle(
            color: AppColors.primaryText,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
        const Text(
          AppStrings.accelerationUnit,
          style: TextStyle(
            color: AppColors.secondaryText,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
