/// 容错计算的评级容错阈值。
///
/// [tolerance] 为达到该评级所允许的最大扣分（万分制刻度）。
const List<({String grade, int tolerance})> gradeTolerances = [
  (grade: 'SSS+', tolerance: 1000),
  (grade: 'SSS', tolerance: 2500),
  (grade: 'SS+', tolerance: 5000),
  (grade: 'SS', tolerance: 10000),
  (grade: 'S+', tolerance: 20000),
  (grade: 'S', tolerance: 35000),
];

/// 容错计算所用的公式版本。
enum FaultToleranceMode {
  /// 现行公式：以 (1,000,000 / 总音符数) 作为素点，
  /// ATTACK 记 0.5 素点，JUSTICE CRITICAL 记 1.01 素点。
  modern,

  /// 旧版公式：JUSTICE 的分母沿用旧写法的 10,000，
  /// 其余与 [modern] 相同，因此 JUSTICE 容错会被放大 100 倍。
  legacy,
}

/// 单个评级下的容错结果。
///
/// [miss] / [attack] / [justice] 分别表示该评级下最多可出现的
/// Miss / Attack / Justice 数量。
class FaultToleranceResult {
  const FaultToleranceResult({
    required this.grade,
    required this.miss,
    required this.attack,
    required this.justice,
  });

  final String grade;
  final int miss;
  final int attack;
  final int justice;

  @override
  String toString() => '$grade: 最多可有 $miss 个M / $attack 个A / $justice 个J';
}

/// 计算各评级的容错数量。
///
/// 以 (1,000,000 / 总音符数) 作为素点（[FaultToleranceMode.legacy] 下
/// JUSTICE 的分母为 10,000）：
/// (素点 × 1.01 × JUSTICE CRITICAL 数) + (素点 × JUSTICE 数) +
/// (素点 × 0.5 × ATTACK 数) = 该乐曲的得分。
///
/// [mode] 为计算所用公式版本，默认 [FaultToleranceMode.modern]。
/// [countdown] 为真时视作已经失误一次：M / A 各减 1，J 减 146。
List<FaultToleranceResult> calculate({
  required int total,
  required bool countdown,
  FaultToleranceMode mode = FaultToleranceMode.modern,
}) {
  if (total <= 0) {
    return const [];
  }
  final double point = 1000000 / total;
  final double criticalPoint = point * 1.01;
  final double attackPoint = point * 0.5;
  final double justicePoint = mode == FaultToleranceMode.legacy
      ? 10000 / total
      : point;

  int countdownValue(int value, int delta) {
    if (!countdown) {
      return value;
    }
    final int result = value - delta;
    return result < 0 ? 0 : result;
  }

  return gradeTolerances
      .map((({String grade, int tolerance}) item) {
        final int justice = item.tolerance ~/ justicePoint;
        return FaultToleranceResult(
          grade: item.grade,
          miss: countdownValue(item.tolerance ~/ criticalPoint, 1),
          attack: countdownValue(item.tolerance ~/ attackPoint, 1),
          justice: justice >= total ? 0 : countdownValue(justice, 146),
        );
      })
      .toList(growable: false);
}

/// 当前公式下 JUSTICE 的分母素点，供界面展示换算基准。
double justicePointFor({required int total, required FaultToleranceMode mode}) {
  if (total <= 0) {
    return 0;
  }
  return mode == FaultToleranceMode.legacy ? 10000 / total : 1000000 / total;
}
