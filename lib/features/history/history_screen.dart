import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_strings.dart';
import '../../core/routes/app_routes.dart';
import '../../data/dummy_data.dart';
import '../../models/fall_event_model.dart';
import '../../widgets/bottom_nav_bar.dart';
import '../../widgets/healthcare_card.dart';
import 'widgets/history_card.dart';
import 'widgets/history_filter.dart';

// Reference-matched Event History screen with light wave backdrop, clean header,
// pill filters (All/Today/This Week/This Month), timeline cards, and calendar graphic.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({
    super.key,
    this.events,
    this.referenceTime,
    this.onOpenAlertDetails,
    this.onTabSelected,
  });

  final List<FallEventModel>? events;
  final DateTime? referenceTime;
  final ValueChanged<FallEventModel>? onOpenAlertDetails;
  final ValueChanged<int>? onTabSelected;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  HistoryFilterOption _selectedFilter = HistoryFilterOption.all;

  List<FallEventModel> _filterEvents(List<FallEventModel> source) {
    final DateTime now = widget.referenceTime ?? DateTime.now();
    final DateTime startOfToday = DateTime(now.year, now.month, now.day);
    final DateTime endOfToday = startOfToday.add(const Duration(days: 1));
    final DateTime weekStart = startOfToday.subtract(const Duration(days: 6));

    // Event History strictly includes only Fall Detected records.
    final List<FallEventModel> fallOnly = source
        .where((FallEventModel e) => e.eventType == 'Fall Detected')
        .where((FallEventModel e) {
          switch (_selectedFilter) {
            case HistoryFilterOption.all:
              return true;
            case HistoryFilterOption.today:
              return !e.timestamp.isBefore(startOfToday) &&
                  e.timestamp.isBefore(endOfToday);
            case HistoryFilterOption.thisWeek:
              return !e.timestamp.isBefore(weekStart) &&
                  e.timestamp.isBefore(endOfToday);
            case HistoryFilterOption.thisMonth:
              return e.timestamp.year == now.year &&
                  e.timestamp.month == now.month;
          }
        })
        .toList(growable: false)
      ..sort(
        (FallEventModel a, FallEventModel b) =>
            b.timestamp.compareTo(a.timestamp),
      );

    return fallOnly;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.events != null) {
      return _buildScaffold(context, sourceEvents: widget.events!);
    }

    return ListenableBuilder(
      listenable: DummyData.store,
      builder: (BuildContext context, _) {
        return _buildScaffold(
          context,
          sourceEvents: DummyData.store.fallEvents,
        );
      },
    );
  }

  Widget _buildScaffold(
    BuildContext context, {
    required List<FallEventModel> sourceEvents,
  }) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final List<FallEventModel> allFallEvents = sourceEvents
        .where((FallEventModel e) => e.eventType == 'Fall Detected')
        .toList(growable: false);
    final List<FallEventModel> filteredEvents = _filterEvents(allFallEvents);
    final int attentionCount = allFallEvents
        .where((FallEventModel e) => e.status == FallEventStatus.needsAttention)
        .length;

    return Scaffold(
      body: LightWaveBackdrop(
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: AppConstants.paddingLarge),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight - 24).clamp(0.0, 4000.0),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        CleanPageHeader(
                          title: AppStrings.historyTitle,
                          onBack: Navigator.canPop(context)
                              ? () => Navigator.pop(context)
                              : () {
                                  if (widget.onTabSelected != null) {
                                    widget.onTabSelected!(0);
                                  } else {
                                    Navigator.pushReplacementNamed(
                                      context,
                                      AppRoutes.home,
                                    );
                                  }
                                },
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppConstants.paddingMedium,
                            8,
                            AppConstants.paddingMedium,
                            0,
                          ),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 640),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: <Widget>[
                                  Center(
                                    child: HistoryFilter(
                                      selectedFilter: _selectedFilter,
                                      onChanged: (HistoryFilterOption option) {
                                        setState(() {
                                          _selectedFilter = option;
                                        });
                                      },
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                  if (filteredEvents.isEmpty)
                                    _EmptyHistoryCard(
                                      textTheme: textTheme,
                                      message: allFallEvents.isEmpty
                                          ? AppStrings.noFallEventsRecordedYet
                                          : AppStrings.noFallEventsForFilter,
                                    )
                                  else
                                    Column(
                                      children: List<Widget>.generate(
                                        filteredEvents.length,
                                        (int index) {
                                          final FallEventModel event =
                                              filteredEvents[index];
                                          return HistoryCard(
                                            event: event,
                                            isFirst: index == 0,
                                            isLast:
                                                index ==
                                                filteredEvents.length - 1,
                                            onTap: () {
                                              if (widget.onOpenAlertDetails !=
                                                  null) {
                                                widget.onOpenAlertDetails!(
                                                  event,
                                                );
                                              } else {
                                                Navigator.pushNamed(
                                                  context,
                                                  AppRoutes.alertDetails,
                                                  arguments: event,
                                                );
                                              }
                                            },
                                          );
                                        },
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (filteredEvents.isNotEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 16, bottom: 4),
                        child: _HistoryCalendarIllustration(),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
      bottomNavigationBar: BottomNavBar(
        currentIndex: 3,
        alertCount: attentionCount,
        onTap: widget.onTabSelected,
      ),
    );
  }
}

class _EmptyHistoryCard extends StatelessWidget {
  const _EmptyHistoryCard({
    required this.textTheme,
    required this.message,
  });

  final TextTheme textTheme;
  final String message;

  @override
  Widget build(BuildContext context) {
    return HealthcareCard(
      borderRadius: AppConstants.radiusXLarge,
      padding: const EdgeInsets.all(AppConstants.paddingXLarge),
      child: Column(
        children: <Widget>[
          const _HistoryCalendarBadge(),
          const SizedBox(height: 14),
          Text(
            message,
            textAlign: TextAlign.center,
            style: textTheme.titleMedium?.copyWith(
              color: AppColors.navy,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            AppStrings.historySubtitle,
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.secondaryText,
            ),
          ),
        ],
      ),
    );
  }
}

// Reference bottom calendar-with-clock illustration flanked by botanical leaves.
class _HistoryCalendarIllustration extends StatelessWidget {
  const _HistoryCalendarIllustration();

  @override
  Widget build(BuildContext context) {
    return const Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SizedBox(
          width: 170,
          height: 92,
          child: CustomPaint(
            painter: _CalendarBotanicalPainter(),
            child: Center(
              child: _HistoryCalendarBadge(),
            ),
          ),
        ),
        SizedBox(height: 4),
        Text(
          AppStrings.historySubtitle,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.secondaryText,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _HistoryCalendarBadge extends StatelessWidget {
  const _HistoryCalendarBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 68,
      height: 64,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.primaryBlue.withValues(alpha: 0.25),
          width: 1.5,
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.primaryBlue.withValues(alpha: 0.12),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: <Widget>[
          Container(
            height: 18,
            decoration: const BoxDecoration(
              color: AppColors.primaryBlue,
              borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
            ),
          ),
          const Expanded(
            child: Center(
              child: Icon(
                Icons.schedule_rounded,
                color: AppColors.teal,
                size: 26,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CalendarBotanicalPainter extends CustomPainter {
  const _CalendarBotanicalPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double cx = size.width / 2;
    final double cy = size.height / 2 + 4;

    final Paint halo = Paint()
      ..color = AppColors.teal.withValues(alpha: 0.08);
    canvas.drawCircle(Offset(cx, cy), 42, halo);

    final Paint leafTeal = Paint()
      ..color = AppColors.teal.withValues(alpha: 0.24);
    final Paint leafBlue = Paint()
      ..color = AppColors.primaryBlue.withValues(alpha: 0.16);

    void drawLeaf(Offset anchor, double angle, Size leafSize, Paint paint) {
      canvas.save();
      canvas.translate(anchor.dx, anchor.dy);
      canvas.rotate(angle);
      final Rect rect = Rect.fromCenter(
        center: Offset.zero,
        width: leafSize.width,
        height: leafSize.height,
      );
      canvas.drawOval(rect, paint);
      canvas.restore();
    }

    drawLeaf(Offset(cx - 48, cy + 16), -0.55, const Size(16, 34), leafTeal);
    drawLeaf(Offset(cx - 60, cy + 25), -0.85, const Size(13, 26), leafBlue);
    drawLeaf(Offset(cx + 48, cy + 16), 0.55, const Size(16, 34), leafTeal);
    drawLeaf(Offset(cx + 60, cy + 25), 0.85, const Size(13, 26), leafBlue);
  }

  @override
  bool shouldRepaint(covariant _CalendarBotanicalPainter oldDelegate) => false;
}
