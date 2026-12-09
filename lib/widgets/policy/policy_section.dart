import 'package:caloreat_mobile/main.dart';
import 'package:material_ui/material_ui.dart';

class PolicySectionData {
  const PolicySectionData({required this.title, required this.body});

  final String title;
  final String body;
}

const List<PolicySectionData> termsPrivacySections = [
  PolicySectionData(
    title: '1. Data We Collect',
    body:
        'We collect your account details (name, username, and email) to authenticate your session and show your name on reviews. If you set up your nutrition profile, we store your sex, birth date, height, weight, activity level, weight goal, and logged meals to calculate BMR, TDEE, daily calorie targets, and personalized portion guides.',
  ),
  PolicySectionData(
    title: '2. Storage & Offline Cache',
    body:
        'Your account and nutrition data are synced with the CALOREAT server over HTTPS using token authentication. On your device, local storage (Hive) saves only your Dark Mode preference and cached community reviews so you can still read reviews while offline.',
  ),
  PolicySectionData(
    title: '3. Third-Party Services',
    body:
        'Food catalog search and barcode lookup query Open Food Facts. Only your search query or product barcode is sent to retrieve nutrition facts—your personal account and profile details are never shared.',
  ),
  PolicySectionData(
    title: '4. Health & Nutrition Disclaimer',
    body:
        'Calorie targets, BMR/TDEE estimates, nutrition breakdowns, and Isi Piringku portion guides are provided for general wellness and educational tracking only. They are not a substitute for professional medical or dietary advice.',
  ),
  PolicySectionData(
    title: '5. Community Guidelines & Your Control',
    body:
        'Reviews you submit are visible to other users. Please keep feedback respectful and free of spam or abusive content; administrators may remove reviews that violate these guidelines. You can update your profile, delete your meal logs or review, or log out at any time.',
  ),
];

const String termsPrivacyFooter =
    'Developed by PBP Kelompok D4 · Faculty of Computer Science, Universitas Indonesia.';

class PolicySection extends StatelessWidget {
  const PolicySection({super.key, required this.data});

  final PolicySectionData data;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            data.title,
            style: textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            data.body,
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
              height: 1.45,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}
