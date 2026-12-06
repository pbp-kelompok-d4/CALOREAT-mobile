import 'package:caloreat_mobile/main.dart';
import 'package:caloreat_mobile/services/api_client.dart';
import 'package:caloreat_mobile/services/auth_helpers.dart';
import 'package:caloreat_mobile/services/auth_state.dart';
import 'package:caloreat_mobile/widgets/auth/auth_error_banner.dart';
import 'package:caloreat_mobile/widgets/auth/auth_primary_button.dart';
import 'package:caloreat_mobile/widgets/auth/auth_text_field.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class LoginForm extends StatefulWidget {
  const LoginForm({super.key, required this.onSuccess, required this.onGuest});

  final VoidCallback onSuccess;
  final VoidCallback onGuest;

  @override
  State<LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<LoginForm> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isSubmitting = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_formKey.currentState?.validate() != true) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _isSubmitting = true;
      _error = null;
    });

    final auth = context.read<AuthState>();
    try {
      // Django usernames are the user's email, so the email goes in `username`.
      await auth.login(
        normalizeEmail(_emailController.text),
        _passwordController.text,
      );
      if (!mounted) return;
      widget.onSuccess();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.statusCode == 400
            ? 'Incorrect email or password.'
            : 'Log in failed (${e.statusCode}). Please try again.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not reach the server. Check your connection.';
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
            label: 'Email',
            controller: _emailController,
            icon: Icons.mail_outline,
            hint: 'rina@email.com',
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            validator: (value) =>
                (value == null || value.trim().isEmpty)
                ? 'Email is required'
                : null,
          ),
          const SizedBox(height: 16),
          AuthTextField(
            label: 'Password',
            controller: _passwordController,
            icon: Icons.lock_outline,
            hint: 'Enter your password',
            isPassword: true,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
            validator: (value) =>
                (value == null || value.isEmpty)
                ? 'Password is required'
                : null,
          ),
          if (_error != null) ...[
            const SizedBox(height: 16),
            AuthErrorBanner(message: _error!),
          ],
          const SizedBox(height: 20),
          AuthPrimaryButton(
            label: 'Log in',
            isLoading: _isSubmitting,
            onPressed: _submit,
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: _isSubmitting ? null : widget.onGuest,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.textPrimary,
              minimumSize: const Size.fromHeight(54),
              side: const BorderSide(color: AppColors.border),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              textStyle: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            child: const Text('Continue as guest'),
          ),
        ],
      ),
    );
  }
}