import 'package:caloreat_mobile/main.dart';
import 'package:caloreat_mobile/models/user.dart';
import 'package:material_ui/material_ui.dart';

/// Dark circle with a gold ring showing the user's initial.
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.user, this.radius = 20});

  final User? user;
  final double radius;

  String get _initial {
    final name = user?.name.trim() ?? '';
    final source = name.isNotEmpty ? name : (user?.email.trim() ?? '');
    if (source.isEmpty) return '?';
    return String.fromCharCode(source.runes.first).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Account avatar, initial $_initial',
      excludeSemantics: true,
      child: Container(
        width: radius * 2,
        height: radius * 2,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.darkMode
              ? const Color(0xFF77746B)
              : AppColors.textPrimary,
          border: Border.all(color: AppColors.primary, width: 2.5),
        ),
        child: Text(
          _initial,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: radius * 0.85,
          ),
        ),
      ),
    );
  }
}
