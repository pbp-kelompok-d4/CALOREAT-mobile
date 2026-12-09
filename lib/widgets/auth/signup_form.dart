import 'package:caloreat_mobile/services/api_client.dart';
import 'package:caloreat_mobile/services/auth_helpers.dart';
import 'package:caloreat_mobile/services/auth_state.dart';
import 'package:caloreat_mobile/widgets/auth/auth_error_banner.dart';
import 'package:caloreat_mobile/widgets/auth/auth_primary_button.dart';
import 'package:caloreat_mobile/widgets/auth/auth_text_field.dart';
import 'package:caloreat_mobile/widgets/policy/terms_privacy_sheet.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class SignUpForm extends StatefulWidget {
  const SignUpForm({super.key, required this.onSuccess});

  final VoidCallback onSuccess;

  @override
  State<SignUpForm> createState() => _SignUpFormState();
}

class _SignUpFormState extends State<SignUpForm> {
  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static const _registeredButNotLoggedIn =
      'Account created, but automatic log in failed. Please log in manually.';

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  final Map<String, String> _fieldErrors = {};
  bool _isSubmitting = false;
  String? _formError;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _clearFieldError(String field) {
    if (_fieldErrors.containsKey(field)) {
      setState(() => _fieldErrors.remove(field));
    }
  }

  Future<void> _submit() async {
    if (_formKey.currentState?.validate() != true) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _isSubmitting = true;
      _formError = null;
      _fieldErrors.clear();
    });

    final auth = context.read<AuthState>();
    final email = normalizeEmail(_emailController.text);
    final password = _passwordController.text;
    var registered = false;

    try {
      await auth.register({
        'full_name': _nameController.text.trim(),
        'email': email,
        'password': password,
      });
      registered = true;
      // The register endpoint returns no token, so log in right away.
      await auth.login(email, password);
      if (!mounted) return;
      widget.onSuccess();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        if (registered) {
          _formError = _registeredButNotLoggedIn;
          return;
        }
        final errors = e.statusCode == 400
            ? parseRegisterErrors(e)
            : const <String, String>{};
        _fieldErrors.addAll(errors);
        _formError =
            errors['__all__'] ??
            (errors.isEmpty
                ? 'Sign up failed (${e.statusCode}). Please try again.'
                : null);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _formError = registered
            ? _registeredButNotLoggedIn
            : 'Could not reach the server. Check your connection.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AuthTextField(
            label: 'Full name',
            controller: _nameController,
            icon: Icons.person_outline,
            hint: 'Rina Wijaya',
            keyboardType: TextInputType.name,
            textInputAction: TextInputAction.next,
            errorText: _fieldErrors['full_name'],
            onChanged: (_) => _clearFieldError('full_name'),
            validator: (value) {
              final name = value?.trim() ?? '';
              if (name.isEmpty) return 'Full name is required';
              if (name.length > 150) return 'Full name is too long';
              return null;
            },
          ),
          const SizedBox(height: 16),
          AuthTextField(
            label: 'Email',
            controller: _emailController,
            icon: Icons.mail_outline,
            hint: 'rina@email.com',
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            errorText: _fieldErrors['email'],
            onChanged: (_) => _clearFieldError('email'),
            validator: (value) {
              final email = value?.trim() ?? '';
              if (email.isEmpty) return 'Email is required';
              if (!_emailPattern.hasMatch(email)) return 'Enter a valid email';
              return null;
            },
          ),
          const SizedBox(height: 16),
          AuthTextField(
            label: 'Password',
            controller: _passwordController,
            icon: Icons.lock_outline,
            hint: 'Create a strong password',
            isPassword: true,
            textInputAction: TextInputAction.done,
            errorText: _fieldErrors['password'],
            onChanged: (_) => _clearFieldError('password'),
            onSubmitted: (_) => _submit(),
            validator: (value) {
              final password = value ?? '';
              if (password.isEmpty) return 'Password is required';
              if (password.length < 8) return 'At least 8 characters';
              return null;
            },
          ),
          if (_formError != null) ...[
            const SizedBox(height: 16),
            AuthErrorBanner(message: _formError!),
          ],
          const SizedBox(height: 20),
          AuthPrimaryButton(
            label: 'Create account',
            isLoading: _isSubmitting,
            onPressed: _submit,
          ),
          const SizedBox(height: 6),
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () {
              HapticFeedback.mediumImpact();
              showTermsPrivacySheet(context);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              child: Text.rich(
                TextSpan(
                  text: 'By signing up you agree to the Caloreat ',
                  children: [
                    TextSpan(
                      text: 'Terms of Service & Privacy Policy',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.w700,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                    const TextSpan(text: '.'),
                  ],
                ),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
