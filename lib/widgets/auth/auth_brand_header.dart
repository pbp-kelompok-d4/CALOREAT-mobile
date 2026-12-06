import 'package:material_ui/material_ui.dart';

class AuthBrandHeader extends StatelessWidget {
  const AuthBrandHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Image.asset(
          'assets/image/logo_caloreat.png',
          height: 48,
          width: 48,
          fit: BoxFit.contain,
        ),
        const SizedBox(width: 10),
        Text(
          'caloreat',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontSize: 28,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}
