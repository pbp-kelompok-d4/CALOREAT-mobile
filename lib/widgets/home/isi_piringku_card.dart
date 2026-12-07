import 'package:caloreat_mobile/main.dart';
import 'package:caloreat_mobile/screens/portion.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

class IsiPiringkuCard extends StatelessWidget {
  const IsiPiringkuCard({super.key});

  static const Color _proteinColor = Color(0xFFE55B3C);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFECF9F2),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: Color(0xFFD8EBE0)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const PortionPage()),
          );
        },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 8),
                        Text(
                          'Portion Guide',
                          style: GoogleFonts.outfit(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Find your portion guidance here!',
                          style: GoogleFonts.outfit(
                            fontSize: 13,
                            height: 1.35,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: AppColors.surface,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.textPrimary,
                      size: 20,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 6,
                children: [
                  Expanded(
                    flex: 2,
                    child: _PlateSegment(
                      barColor: AppColors.success,
                      labelColor: Color(0xFF117A49),
                      label: '50% Veggies',
                    ),
                  ),
                  Expanded(
                    child: _PlateSegment(
                      barColor: _proteinColor,
                      labelColor: Color(0xFFB33B20),
                      label: '25% Protein',
                    ),
                  ),
                  Expanded(
                    child: _PlateSegment(
                      barColor: AppColors.primary,
                      labelColor: Color(0xFF7A5800),
                      label: '25% Carbs',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlateSegment extends StatelessWidget {
  const _PlateSegment({
    required this.barColor,
    required this.labelColor,
    required this.label,
  });

  final Color barColor;
  final Color labelColor;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 8,
          decoration: BoxDecoration(
            color: barColor,
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.outfit(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: labelColor,
          ),
        ),
      ],
    );
  }
}
