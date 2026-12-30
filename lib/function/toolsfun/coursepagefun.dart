import 'package:chusearchsong_flutter/function/writeandreadfun.dart';
import 'package:flutter/material.dart';

/// 段位课题中的单曲
class CourseSong {
  const CourseSong({
    required this.id,
    required this.title,
    required this.difficulty,
  });

  final int id;
  final String title;
  final int difficulty;
}

/// 随机段位中某一首曲目的定数区间
class CourseLevelRange {
  const CourseLevelRange({required this.minLevel, required this.maxLevel});

  final double minLevel;
  final double maxLevel;
}

/// 一个段位认定课题
class CourseInfo {
  const CourseInfo({
    required this.id,
    required this.name,
    required this.category,
    required this.life,
    required this.recover,
    required this.damage,
    required this.songs,
    required this.levelRanges,
    required this.pools,
  });

  final int id;
  final String name;
  final String category;
  final int life;
  final int recover;

  /// 判定扣血，键为 justice_critical / justice / attack / miss
  final Map<String, int> damage;

  /// 固定曲目
  final List<CourseSong> songs;

  /// 随机段位的定数区间
  final List<CourseLevelRange> levelRanges;

  /// 随机段位的曲池
  final List<List<CourseSong>> pools;

  /// 固定曲目、定数区间、曲池三选一，后两者为随机课题
  bool get isRandom => levelRanges.isNotEmpty || pools.isNotEmpty;

  /// 课题曲目数量，随机曲池按整个池计算
  int get songCount => songs.isNotEmpty
      ? songs.length
      : (levelRanges.isNotEmpty
            ? levelRanges.length
            : pools.fold(0, (sum, pool) => sum + pool.length));
}

/// 从本地缓存读取并解析段位课题列表
Future<List<CourseInfo>> loadCourseList() async {
  final List rawCourses = await (await ReadData.create()).readCourseData();
  final List<CourseInfo> courses = <CourseInfo>[
    for (final dynamic raw in rawCourses)
      if (raw is Map) parseCourse(Map<String, dynamic>.from(raw)),
  ];
  if (courses.isEmpty) {
    throw Exception('缓存中未找到段位数据');
  }
  return courses;
}

/// 解析单个段位课题
CourseInfo parseCourse(Map<String, dynamic> json) {
  final dynamic rawDamage = json['damage'];
  return CourseInfo(
    id: asCourseInt(json['id']),
    name: '${json['name'] ?? ''}'.trim(),
    category: '${json['category'] ?? '未知段位'}'.trim(),
    life: asCourseInt(json['life']),
    recover: asCourseInt(json['recover']),
    damage: rawDamage is Map
        ? <String, int>{
            for (final MapEntry<dynamic, dynamic> entry in rawDamage.entries)
              '${entry.key}': asCourseInt(entry.value),
          }
        : const <String, int>{},
    songs: parseCourseSongs(json['songs']),
    levelRanges: <CourseLevelRange>[
      for (final dynamic item in asCourseList(json['level_ranges']))
        if (item is Map)
          CourseLevelRange(
            minLevel: asCourseDouble(item['min_level']),
            maxLevel: asCourseDouble(item['max_level']),
          ),
    ],
    pools: <List<CourseSong>>[
      for (final dynamic pool in asCourseList(json['pools']))
        if (pool is List) parseCourseSongs(pool),
    ],
  );
}

List<CourseSong> parseCourseSongs(dynamic raw) {
  return <CourseSong>[
    for (final dynamic item in asCourseList(raw))
      if (item is Map)
        CourseSong(
          id: asCourseInt(item['id']),
          title: '${item['title'] ?? ''}'.trim(),
          difficulty: asCourseInt(item['difficulty']),
        ),
  ];
}

List<dynamic> asCourseList(dynamic value) =>
    value is List ? value : const <dynamic>[];

int asCourseInt(dynamic value) =>
    value is num ? value.toInt() : int.tryParse('$value') ?? 0;

double asCourseDouble(dynamic value) =>
    value is num ? value.toDouble() : double.tryParse('$value') ?? 0;

/// 段位等级顺序，未收录的等级排在最后
const List<String> courseCategoryOrder = <String>[
  'CLASS Ⅰ',
  'CLASS Ⅱ',
  'CLASS Ⅲ',
  'CLASS Ⅳ',
  'CLASS Ⅴ',
  'CLASS ∞',
  'CLASS SP',
];

/// 按段位等级顺序返回数据中出现过的等级
List<String> returnCourseCategories(List<CourseInfo> courses) {
  final Set<String> found = <String>{
    for (final CourseInfo course in courses) course.category,
  };
  return <String>[
    for (final String category in courseCategoryOrder)
      if (found.contains(category)) category,
    ...found.where(
      (String category) => !courseCategoryOrder.contains(category),
    ),
  ];
}

/// 筛选指定等级的课题
List<CourseInfo> returnCoursesByCategory(
  List<CourseInfo> courses,
  String category,
) {
  return <CourseInfo>[
    for (final CourseInfo course in courses)
      if (course.category == category) course,
  ];
}

/// 统计某个等级的随机课题数量
int returnCourseRandomCount(List<CourseInfo> courses) =>
    courses.where((CourseInfo course) => course.isRandom).length;

Color returnCourseCategoryColor(String category) => switch (category) {
  'CLASS Ⅰ' => Colors.green,
  'CLASS Ⅱ' => Colors.lightBlue,
  'CLASS Ⅲ' => Colors.orange,
  'CLASS Ⅳ' => Colors.red,
  'CLASS Ⅴ' => Colors.deepPurple,
  'CLASS ∞' => Colors.purpleAccent,
  'CLASS SP' => Colors.pink,
  _ => Colors.blueGrey,
};

Color returnCourseDifficultyColor(int difficulty) => switch (difficulty) {
  0 => Colors.green,
  1 => Colors.orange,
  2 => Colors.red,
  3 => Colors.purple,
  4 => Colors.black,
  5 => Colors.pink,
  _ => Colors.grey,
};

String returnCourseDifficultyName(int difficulty) => switch (difficulty) {
  0 => 'BASIC',
  1 => 'ADVANCED',
  2 => 'EXPERT',
  3 => 'MASTER',
  4 => 'ULTIMA',
  5 => 'WORLD\'S END',
  _ => '未知',
};

/// 判定伤害的短名称
String returnCourseDamageShortName(String key) => switch (key) {
  'justice_critical' => 'JC',
  'justice' => 'J',
  'attack' => 'ATTACK',
  'miss' => 'MISS',
  _ => key,
};

/// 判定伤害的完整名称
String returnCourseDamageName(String key) => switch (key) {
  'justice_critical' => 'JUSTICE CRITICAL',
  'justice' => 'JUSTICE',
  'attack' => 'ATTACK',
  'miss' => 'MISS',
  _ => key,
};

/// 正数为扣血，负数为回血
Color returnCourseDamageColor(int value) {
  if (value > 0) return Colors.redAccent;
  if (value < 0) return Colors.teal;
  return Colors.blueGrey;
}

String returnCourseLevelRangeText(CourseLevelRange range) {
  final String min = range.minLevel.toStringAsFixed(1);
  final String max = range.maxLevel.toStringAsFixed(1);
  return min == max ? min : '$min ~ $max';
}

String returnCourseJacketUrl(int songId) =>
    'https://assets2.lxns.net/chunithm/jacket/$songId.png';

/// 从本地缓存曲目数据中取谱面定数，取不到时返回 -1
double returnCourseSongLevel({
  required int songId,
  required int difficulty,
  required Map<String, dynamic> songsData,
}) {
  final dynamic songs = songsData['songs'];
  if (songs is! List) return -1;
  for (final dynamic song in songs) {
    if (song is! Map || song['id'] != songId) continue;
    final dynamic difficulties = song['difficulties'];
    if (difficulties is! List) return -1;
    for (final dynamic item in difficulties) {
      if (item is! Map || item['difficulty'] != difficulty) continue;
      final dynamic value = item['level_value'] ?? item['level'];
      return asCourseDouble(value);
    }
    return -1;
  }
  return -1;
}
