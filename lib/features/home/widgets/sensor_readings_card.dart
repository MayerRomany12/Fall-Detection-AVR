import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../models/sensor_model.dart';

// Separate white Sensor Readings card matching the reference three-column layout
// with ascending signal bars, ADXL345 badge, and colored directional axis icons.
class SensorReadingsCard extends StatelessWidget {
  const SensorReadingsCard({
    super.key,
    required this.sensor,
    this.referenceTime,
  });

  final SensorModel sensor;
  final DateTime? referenceTime;

  @override
  Widget build(BuildContext context) {
    final bool hasRecent = sensor.hasRecentData(referenceTime: referenceTime);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.055),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const _SignalBarsIcon(),
              const SizedBox(width: 9),
              const Expanded(
                child: Text(
                  AppStrings.sensorReadingsTitle,
                  style: TextStyle(
                    color: AppColors.navy,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.neutralBackground,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  sensor.sensorName,
                  style: const TextStyle(
                    color: AppColors.navy,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          IntrinsicHeight(
            child: Row(
              children: <Widget>[
                Expanded(
                  child: _AxisColumn(
                    icon: Icons.swap_horiz_rounded,
                    iconColor: AppColors.primaryBlue,
                    axisLabel: AppStrings.xAxisLabel,
                    valueText: hasRecent ? sensor.x.toStringAsFixed(2) : '--',
                  ),
                ),
                const VerticalDivider(
                  width: 1,
                  thickness: 1,
                  indent: 4,
                  endIndent: 4,
                  color: AppColors.border,
                ),
                Expanded(
                  child: _AxisColumn(
                    icon: Icons.swap_vert_rounded,
                    iconColor: AppColors.teal,
                    axisLabel: AppStrings.yAxisLabel,
                    valueText: hasRecent ? sensor.y.toStringAsFixed(2) : '--',
                  ),
                ),
                const VerticalDivider(
                  width: 1,
                  thickness: 1,
                  indent: 4,
                  endIndent: 4,
                  color: AppColors.border,
                ),
                  Expanded(
                    child: _AxisColumn(
                      icon: Icons.open_in_full_rounded,
                      iconColor: AppColors.navy,
                      axisLabel: AppStrings.zAxisLabel,
                      valueText: hasRecent ? sensor.z.toStringAsFixed(2) : '--',
                    ),
                  ),
                ],
              ),
            ),
            const Divider(
              height: 24,
              thickness: 1,
              color: AppColors.border,
            ),
            IntrinsicHeight(
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: _AxisColumn(
                      icon: Icons.compress_rounded,
                      iconColor: AppColors.teal,
                      axisLabel: 'Velostat',
                      valueText: hasRecent && sensor.velostatOk
                          ? '${sensor.velostat}'
                          : '--',
                      unitText: 'ADC (PA0)',
                    ),
                  ),
                  const VerticalDivider(
                    width: 1,
                    thickness: 1,
                    indent: 4,
                    endIndent: 4,
                    color: AppColors.border,
                  ),
                  Expanded(
                    child: _AxisColumn(
                      icon: Icons.sensors_rounded,
                      iconColor: AppColors.primaryBlue,
                      axisLabel: 'Piezo',
                      valueText: hasRecent && sensor.piezoOk
                          ? '${sensor.piezo}'
                          : '--',
                      unitText: 'ADC (PA7)',
                    ),
                  ),
                  const VerticalDivider(
                    width: 1,
                    thickness: 1,
                    indent: 4,
                    endIndent: 4,
                    color: AppColors.border,
                  ),
                  Expanded(
                    child: _AxisColumn(
                      icon: sensor.strapClosed
                          ? Icons.verified_user_rounded
                          : Icons.warning_amber_rounded,
                      iconColor: sensor.strapClosed
                          ? AppColors.success
                          : AppColors.danger,
                      axisLabel: 'Strap',
                      valueText: hasRecent
                          ? (sensor.strapClosed ? 'Closed' : 'Open')
                          : '--',
                      unitText: 'PB3',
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

  class _AxisColumn extends StatelessWidget {
    const _AxisColumn({
      required this.icon,
      required this.iconColor,
      required this.axisLabel,
      required this.valueText,
      this.unitText = AppStrings.accelerationUnit,
    });

    final IconData icon;
    final Color iconColor;
    final String axisLabel;
    final String valueText;
    final String unitText;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: 17, color: iconColor),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  axisLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              valueText,
              style: const TextStyle(
                color: AppColors.navy,
                fontSize: 21,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            unitText,
            style: const TextStyle(
              color: AppColors.secondaryText,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _SignalBarsIcon extends StatelessWidget {
  const _SignalBarsIcon();

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _bar(6, AppColors.teal),
        const SizedBox(width: 2.5),
        _bar(10, AppColors.teal),
        const SizedBox(width: 2.5),
        _bar(14, AppColors.primaryBlue),
        const SizedBox(width: 2.5),
        _bar(18, AppColors.navy),
      ],
    );
  }

  Widget _bar(double height, Color color) {
    return Container(
      width: 3.5,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}
