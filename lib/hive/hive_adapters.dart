import 'package:caloreat_mobile/models/review.dart';
import 'package:hive_ce/hive_ce.dart';

part 'hive_adapters.g.dart';

@GenerateAdapters([AdapterSpec<Review>()])
class HiveAdapters {}
