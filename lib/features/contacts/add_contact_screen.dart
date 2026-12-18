import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_strings.dart';
import '../../core/utils/validators.dart';
import '../../data/dummy_data.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/healthcare_card.dart';

// Reference-matched Add Contact screen with mint-teal person+ illustration,
// clean required-marked inputs, Save Contact & Cancel actions, and bottom heart emblem.
class AddContactScreen extends StatefulWidget {
  const AddContactScreen({
    super.key,
    this.onSaveContact,
  });

  final FutureOr<void> Function(String name, String email)? onSaveContact;

  @override
  State<AddContactScreen> createState() => _AddContactScreenState();
}

class _AddContactScreenState extends State<AddContactScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  bool _isSaving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (_isSaving) {
      return;
    }
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final String name = _nameController.text.trim();
    final String email = _emailController.text.trim();

    if (widget.onSaveContact != null) {
      setState(() {
        _isSaving = true;
      });
      try {
        await widget.onSaveContact!(name, email);
      } catch (error) {
        if (!mounted) {
          return;
        }
        setState(() {
          _isSaving = false;
        });
        final String msg =
            error.toString().replaceFirst('Exception: ', '').trim();
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(msg.isEmpty ? 'Unable to save contact.' : msg),
              behavior: SnackBarBehavior.floating,
            ),
          );
        return;
      }
    } else {
      DummyData.store.addContact(name: name, email: email);
    }

    if (!mounted) {
      return;
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: ContactFormLayout(
        formKey: _formKey,
        nameController: _nameController,
        emailController: _emailController,
        heading: AppStrings.addContact,
        badgeIcon: Icons.add_rounded,
        showRequiredAsterisk: true,
        primaryAction: CustomButton(
          label: AppStrings.saveContact,
          isLoading: _isSaving,
          onPressed: _isSaving ? null : _handleSave,
        ),
        secondaryAction: OutlinedButton(
          onPressed: () => Navigator.pop(context),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.navy,
            backgroundColor: AppColors.surface,
            side: const BorderSide(color: AppColors.border, width: 1.2),
          ),
          child: const Text(AppStrings.cancel),
        ),
      ),
    );
  }
}

// Shared clean contact form layout matching both Add Contact and Edit Contact references.
class ContactFormLayout extends StatelessWidget {
  const ContactFormLayout({
    super.key,
    required this.formKey,
    required this.nameController,
    required this.emailController,
    required this.heading,
    required this.badgeIcon,
    required this.primaryAction,
    required this.secondaryAction,
    this.showRequiredAsterisk = false,
    this.primaryFirst = true,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController nameController;
  final TextEditingController emailController;
  final String heading;
  final IconData badgeIcon;
  final Widget primaryAction;
  final Widget secondaryAction;
  final bool showRequiredAsterisk;
  final bool primaryFirst;

  @override
  Widget build(BuildContext context) {
    return LightWaveBackdrop(
      child: Column(
        children: <Widget>[
          CleanPageHeader(title: heading),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppConstants.paddingLarge,
                12,
                AppConstants.paddingLarge,
                AppConstants.paddingLarge,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Form(
                    key: formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Center(
                          child: _ContactAvatarBadge(badgeIcon: badgeIcon),
                        ),
                        const SizedBox(height: 24),
                        _FieldLabel(
                          label: AppStrings.contactName,
                          showAsterisk: showRequiredAsterisk,
                        ),
                        const SizedBox(height: 8),
                        CustomTextField(
                          controller: nameController,
                          hintText: AppStrings.enterContactName,
                          prefixIcon: Icons.person_outline_rounded,
                          prefixIconColor: AppColors.primaryBlue,
                          keyboardType: TextInputType.name,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          validator: AppValidators.validateContactName,
                        ),
                        const SizedBox(height: 18),
                        _FieldLabel(
                          label: AppStrings.emailAddress,
                          showAsterisk: showRequiredAsterisk,
                        ),
                        const SizedBox(height: 8),
                        CustomTextField(
                          controller: emailController,
                          hintText: AppStrings.enterContactEmail,
                          prefixIcon: Icons.email_outlined,
                          prefixIconColor: AppColors.primaryBlue,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.done,
                          validator: AppValidators.validateEmail,
                        ),
                        const SizedBox(height: 28),
                        if (primaryFirst) ...<Widget>[
                          primaryAction,
                          const SizedBox(height: 12),
                          secondaryAction,
                        ] else ...<Widget>[
                          secondaryAction,
                          const SizedBox(height: 12),
                          primaryAction,
                        ],
                        const SizedBox(height: 36),
                        const Center(child: SoftTealHeartEmblem()),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactAvatarBadge extends StatelessWidget {
  const _ContactAvatarBadge({required this.badgeIcon});

  final IconData badgeIcon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 104,
      height: 104,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: AppColors.teal.withValues(alpha: 0.22),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.person_rounded,
              size: 58,
              color: AppColors.primaryBlue,
            ),
          ),
          Positioned(
            right: 4,
            bottom: 4,
            child: Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: AppColors.teal,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.surface, width: 2.2),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: AppColors.teal.withValues(alpha: 0.30),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(
                badgeIcon,
                size: 16,
                color: AppColors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel({
    required this.label,
    required this.showAsterisk,
  });

  final String label;
  final bool showAsterisk;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: Text.rich(
        TextSpan(
          text: label,
          style: const TextStyle(
            color: AppColors.navy,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
          children: showAsterisk
              ? const <InlineSpan>[
                  TextSpan(
                    text: ' *',
                    style: TextStyle(color: AppColors.danger),
                  ),
                ]
              : null,
        ),
      ),
    );
  }
}
