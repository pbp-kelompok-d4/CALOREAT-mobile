import 'package:caloreat_mobile/models/calorie_models.dart';
import 'package:caloreat_mobile/services/auth_state.dart';
import 'package:caloreat_mobile/services/calorie_api_client.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class HomeDateStreakLine extends StatefulWidget {
  const HomeDateStreakLine({super.key});

  @override
  State<HomeDateStreakLine> createState() => _HomeDateStreakLineState();
}

class _HomeDateStreakLineState extends State<HomeDateStreakLine> {
  Future<List<CalorieDayTotal>>? _weekFuture;
  String? _loadedToken;

  static DateTime get _today {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  static String _dateKey(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  static String _formattedDate(DateTime date) {
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${weekdays[date.weekday - 1]}, ${date.day} '
        '${months[date.month - 1]} ${date.year}';
  }

  Future<List<CalorieDayTotal>> _loadWeek(String? token) {
    if (token == null || token.isEmpty) {
      return Future.error(const CalorieApiException(401, 'Not logged in.'));
    }
    return context.read<CalorieApiClient>().getWeekSummary(
      token,
      _dateKey(_today),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final token = context.watch<AuthState>().token;
    if (_weekFuture == null || token != _loadedToken) {
      _loadedToken = token;
      _weekFuture = _loadWeek(token);
    }
  }

  int _activeStreak(List<CalorieDayTotal> days) {
    if (days.isEmpty) return 0;
    var index = days.length - 1;
    if (days[index].kcal <= 0 && index > 0) index--;
    var count = 0;
    for (; index >= 0; index--) {
      if (days[index].kcal <= 0) break;
      count++;
    }
    return count;
  }

  @override
  Widget build(BuildContext context) {
    final date = _today;
    return FutureBuilder<List<CalorieDayTotal>>(
      future: _weekFuture,
      builder: (context, snapshot) {
        final count = snapshot.data == null
            ? null
            : _activeStreak(snapshot.data!);
        final streakLabel = count == null
            ? null
            : count == 0
            ? 'Start your streak today'
            : 'Day ${count == 7 ? '7+' : count} streak active';

        return Text(
          streakLabel == null
              ? _formattedDate(date)
              : '${_formattedDate(date)} · $streakLabel',
          style: GoogleFonts.outfit(
            color: const Color(0xFF756B54),
            fontSize: 13,
          ),
        );
      },
    );
  }
}
