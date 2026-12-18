import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_strings.dart';

// Time range options for filtering recorded fall events.
enum HistoryFilterOption {
  all,
  today,
  thisWeek,
  thisMonth,
}

extension HistoryFilterOptionLabel on HistoryFilterOption {
  String get label {
    switch (this) {
      case HistoryFilterOption.all:
        return AppStrings.filterAll;
      case HistoryFilterOption.today:
        return AppStrings.filterToday;
      case HistoryFilterOption.thisWeek:
        return AppStrings.filterThisWeek;
      case HistoryFilterOption.thisMonth:
        return AppStrings.filterThisMonth;
    }
  }
}

// Reference-matched pill filter bar (solid Teal when active, bordered white when inactive).
class HistoryFilter extends StatelessWidget {
  const HistoryFilter({
    super.key,
    required this.selectedFilter,
    required this.onChanged,
  });

  final HistoryFilterOption selectedFilter;
  final ValueChanged<HistoryFilterOption> onChanged;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: HistoryFilterOption.values.map((HistoryFilterOption option) {
          final bool isSelected = option == selectedFilter;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.teal : AppColors.surface,
                borderRadius: BorderRadius.circular(AppConstants.radiusPill),
                border: Border.all(
                  color: isSelected ? AppColors.teal : AppColors.border,
                  width: AppConstants.borderWidth,
                ),
                boxShadow: isSelected
                    ? <BoxShadow>[
                        BoxShadow(
                          color: AppColors.teal.withValues(alpha: 0.24),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : null,
              ),
              child: Material(
                color: AppColors.transparent,
                borderRadius: BorderRadius.circular(AppConstants.radiusPill),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppConstants.radiusPill),
                  onTap: () => onChanged(option),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Text(
                      option.label,
                      style: TextStyle(
                        color: isSelected
                            ? AppColors.white
                            : AppColors.navy,
                        fontSize: 13,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(growable: false),
      ),
    );
  }
}
