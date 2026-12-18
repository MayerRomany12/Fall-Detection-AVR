import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../data/dummy_data.dart';
import '../../models/contact_model.dart';
import '../../widgets/custom_button.dart';
import 'add_contact_screen.dart';
import 'widgets/contact_card.dart';

// Reference-matched Edit Contact screen with mint-teal person-edit badge,
// pre-filled inputs, soft red Delete Contact button, and teal Save Changes CTA.
class EditContactScreen extends StatefulWidget {
  const EditContactScreen({
    super.key,
    required this.contact,
    this.onUpdateContact,
    this.onDeleteContact,
  });

  final ContactModel contact;
  final FutureOr<void> Function(ContactModel updatedContact)? onUpdateContact;
  final FutureOr<void> Function(ContactModel contact)? onDeleteContact;

  @override
  State<EditContactScreen> createState() => _EditContactScreenState();
}

class _EditContactScreenState extends State<EditContactScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.contact.name);
    _emailController = TextEditingController(text: widget.contact.email);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _handleSaveChanges() async {
    if (_isSubmitting) {
      return;
    }
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final String name = _nameController.text.trim();
    final String email = _emailController.text.trim();

    if (widget.onUpdateContact != null) {
      setState(() {
        _isSubmitting = true;
      });
      try {
        await widget.onUpdateContact!(
          widget.contact.copyWith(name: name, email: email),
        );
      } catch (error) {
        if (!mounted) {
          return;
        }
        setState(() {
          _isSubmitting = false;
        });
        final String msg =
            error.toString().replaceFirst('Exception: ', '').trim();
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(msg.isEmpty ? 'Unable to update contact.' : msg),
              behavior: SnackBarBehavior.floating,
            ),
          );
        return;
      }
    } else {
      DummyData.store.updateContact(
        id: widget.contact.id,
        name: name,
        email: email,
      );
    }

    if (!mounted) {
      return;
    }
    Navigator.pop(context);
  }

  Future<void> _handleDelete() async {
    if (_isSubmitting) {
      return;
    }
    FocusScope.of(context).unfocus();
    final bool confirmed = await showDeleteContactDialog(
      context,
      contactName: widget.contact.name,
    );
    if (!confirmed || !mounted) {
      return;
    }

    if (widget.onDeleteContact != null) {
      setState(() {
        _isSubmitting = true;
      });
      try {
        await widget.onDeleteContact!(widget.contact);
      } catch (error) {
        if (!mounted) {
          return;
        }
        setState(() {
          _isSubmitting = false;
        });
        final String msg =
            error.toString().replaceFirst('Exception: ', '').trim();
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(msg.isEmpty ? 'Unable to delete contact.' : msg),
              behavior: SnackBarBehavior.floating,
            ),
          );
        return;
      }
    } else {
      DummyData.store.deleteContact(widget.contact.id);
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
        heading: AppStrings.editContact,
        badgeIcon: Icons.edit_rounded,
        primaryFirst: false,
        primaryAction: CustomButton(
          label: AppStrings.saveChanges,
          isLoading: _isSubmitting,
          onPressed: _isSubmitting ? null : _handleSaveChanges,
        ),
        secondaryAction: OutlinedButton.icon(
          onPressed: _isSubmitting ? null : _handleDelete,
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.danger,
            backgroundColor: AppColors.dangerBackground,
            side: BorderSide(
              color: AppColors.danger.withValues(alpha: 0.45),
              width: 1.2,
            ),
          ),
          icon: const Icon(Icons.delete_outline_rounded, size: 19),
          label: const Text(AppStrings.deleteContact),
        ),
      ),
    );
  }
}
