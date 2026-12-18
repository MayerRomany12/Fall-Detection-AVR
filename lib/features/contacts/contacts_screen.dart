import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_strings.dart';
import '../../core/routes/app_routes.dart';
import '../../data/dummy_data.dart';
import '../../models/contact_model.dart';
import '../../models/fall_event_model.dart';
import '../../widgets/bottom_nav_bar.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/healthcare_card.dart';
import 'widgets/contact_card.dart';

// Reference-matched Emergency Contacts screen with clean header, contact cards,
// prominent teal Add Contact button, email envelope illustration, and BottomNavBar.
class ContactsScreen extends StatelessWidget {
  const ContactsScreen({
    super.key,
    this.contacts,
    this.alertCount,
    this.onAddContact,
    this.onEditContact,
    this.onDeleteContact,
    this.onTabSelected,
  });

  final List<ContactModel>? contacts;
  final int? alertCount;
  final VoidCallback? onAddContact;
  final ValueChanged<ContactModel>? onEditContact;
  final ValueChanged<ContactModel>? onDeleteContact;
  final ValueChanged<int>? onTabSelected;

  @override
  Widget build(BuildContext context) {
    if (contacts != null) {
      return _buildScaffold(
        context,
        contactList: contacts!,
        activeAlertsCount: alertCount ?? 0,
      );
    }

    return ListenableBuilder(
      listenable: DummyData.store,
      builder: (BuildContext context, _) {
        final AppPreviewStore store = DummyData.store;
        final int activeAlerts = store.fallEvents
            .where(
              (FallEventModel e) => e.status == FallEventStatus.needsAttention,
            )
            .length;
        return _buildScaffold(
          context,
          contactList: store.contacts,
          activeAlertsCount: alertCount ?? activeAlerts,
        );
      },
    );
  }

  Future<void> _confirmAndDelete(
    BuildContext context,
    ContactModel contact,
  ) async {
    final bool confirmed = await showDeleteContactDialog(
      context,
      contactName: contact.name,
    );
    if (!confirmed || !context.mounted) {
      return;
    }

    if (onDeleteContact != null) {
      onDeleteContact!(contact);
    } else {
      DummyData.store.deleteContact(contact.id);
    }
  }

  void _openAddContact(BuildContext context) {
    if (onAddContact != null) {
      onAddContact!();
    } else {
      Navigator.pushNamed(context, AppRoutes.addContact);
    }
  }

  Widget _buildScaffold(
    BuildContext context, {
    required List<ContactModel> contactList,
    required int activeAlertsCount,
  }) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final bool isLimitReached =
        contactList.length >= AppConstants.maxEmergencyContacts;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: LightWaveBackdrop(
        child: Column(
          children: <Widget>[
            CleanPageHeader(
              title: AppStrings.emergencyContactsTitle,
              onBack: () {
                if (Navigator.canPop(context)) {
                  Navigator.pop(context);
                } else {
                  Navigator.pushReplacementNamed(context, AppRoutes.home);
                }
              },
              trailing: IconButton(
                tooltip: AppStrings.addContact,
                onPressed:
                    isLimitReached ? null : () => _openAddContact(context),
                icon: Icon(
                  Icons.person_add_alt_1_outlined,
                  color: isLimitReached
                      ? AppColors.disabledText
                      : AppColors.navy,
                  size: 22,
                ),
              ),
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(
                      AppConstants.paddingMedium,
                      8,
                      AppConstants.paddingMedium,
                      AppConstants.paddingLarge,
                    ),
                    children: <Widget>[
                      Text(
                        AppStrings.emergencyContactsDescription,
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.primaryText,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (contactList.isEmpty)
                        _EmptyContactsCard(textTheme: textTheme)
                      else
                        ...contactList.map(
                          (ContactModel contact) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: ContactCard(
                              contact: contact,
                              onEdit: () {
                                if (onEditContact != null) {
                                  onEditContact!(contact);
                                } else {
                                  Navigator.pushNamed(
                                    context,
                                    AppRoutes.editContact,
                                    arguments: contact,
                                  );
                                }
                              },
                              onDelete: () =>
                                  _confirmAndDelete(context, contact),
                            ),
                          ),
                        ),
                      const SizedBox(height: 6),
                      CustomButton(
                        label: AppStrings.addContact,
                        icon: Icons.add_rounded,
                        onPressed: isLimitReached
                            ? null
                            : () => _openAddContact(context),
                      ),
                      if (isLimitReached) ...<Widget>[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.warningBackground,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.warning.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Row(
                            children: <Widget>[
                              const Icon(
                                Icons.info_outline_rounded,
                                color: AppColors.warning,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  AppStrings.maxContactsReachedMessage,
                                  style: textTheme.bodySmall?.copyWith(
                                    color: AppColors.primaryText,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 22),
                      const Center(
                        child: _ContactsEnvelopeIllustration(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavBar(
        currentIndex: 1,
        alertCount: activeAlertsCount,
        onTap: onTabSelected,
      ),
    );
  }
}

class _EmptyContactsCard extends StatelessWidget {
  const _EmptyContactsCard({required this.textTheme});

  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: HealthcareCard(
        padding: const EdgeInsets.all(AppConstants.paddingLarge),
        child: Column(
          children: <Widget>[
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.teal.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.contacts_outlined,
                color: AppColors.teal,
                size: 28,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              AppStrings.noContactsYet,
              textAlign: TextAlign.center,
              style: textTheme.titleMedium?.copyWith(
                color: AppColors.navy,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              AppStrings.noContactsSubtitle,
              textAlign: TextAlign.center,
              style: textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

// Decorative open envelope with @ symbol and soft leaves matching the reference screen.
class _ContactsEnvelopeIllustration extends StatelessWidget {
  const _ContactsEnvelopeIllustration();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 170,
      height: 112,
      child: Stack(
        alignment: Alignment.topCenter,
        children: <Widget>[
          Positioned.fill(
            child: CustomPaint(
              painter: _EnvelopeIllustrationPainter(),
            ),
          ),
          Positioned(
            top: 26,
            child: Icon(
              Icons.alternate_email_rounded,
              size: 26,
              color: AppColors.primaryBlue,
            ),
          ),
        ],
      ),
    );
  }
}

class _EnvelopeIllustrationPainter extends CustomPainter {
  const _EnvelopeIllustrationPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    final Paint leafPaint = Paint()
      ..color = AppColors.teal.withValues(alpha: 0.22)
      ..style = PaintingStyle.fill;
    final Path leftLeaf = Path()
      ..moveTo(w * 0.25, h * 0.88)
      ..quadraticBezierTo(w * 0.04, h * 0.62, w * 0.14, h * 0.42)
      ..quadraticBezierTo(w * 0.30, h * 0.58, w * 0.28, h * 0.88)
      ..close();
    canvas.drawPath(leftLeaf, leafPaint);

    final Path rightLeaf = Path()
      ..moveTo(w * 0.74, h * 0.88)
      ..quadraticBezierTo(w * 0.96, h * 0.62, w * 0.86, h * 0.40)
      ..quadraticBezierTo(w * 0.70, h * 0.58, w * 0.72, h * 0.88)
      ..close();
    canvas.drawPath(rightLeaf, leafPaint);

    // Back envelope flap.
    final Paint flapPaint = Paint()
      ..color = AppColors.primaryBlue.withValues(alpha: 0.72)
      ..style = PaintingStyle.fill;
    final Path flapPath = Path()
      ..moveTo(w * 0.22, h * 0.42)
      ..lineTo(w * 0.50, h * 0.14)
      ..lineTo(w * 0.78, h * 0.42)
      ..close();
    canvas.drawPath(flapPath, flapPaint);

    // White email letter rising from the envelope.
    final RRect letterRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.28, h * 0.22, w * 0.44, h * 0.48),
      const Radius.circular(8),
    );
    canvas.drawRRect(letterRect, Paint()..color = AppColors.surface);
    canvas.drawRRect(
      letterRect,
      Paint()
        ..color = AppColors.border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // Envelope pocket front.
    final Paint pocketPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[Color(0xFF47B8C8), AppColors.primaryBlue],
      ).createShader(Rect.fromLTWH(w * 0.22, h * 0.42, w * 0.56, h * 0.46));

    final RRect bodyRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.22, h * 0.42, w * 0.56, h * 0.46),
      const Radius.circular(10),
    );
    canvas.drawRRect(bodyRect, pocketPaint);

    final Paint foldPaint = Paint()
      ..color = AppColors.white.withValues(alpha: 0.30)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    canvas.drawLine(
      Offset(w * 0.23, h * 0.44),
      Offset(w * 0.50, h * 0.67),
      foldPaint,
    );
    canvas.drawLine(
      Offset(w * 0.77, h * 0.44),
      Offset(w * 0.50, h * 0.67),
      foldPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _EnvelopeIllustrationPainter oldDelegate) =>
      false;
}
