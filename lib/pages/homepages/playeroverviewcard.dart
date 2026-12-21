import 'package:cached_network_image/cached_network_image.dart';
import 'package:chusearchsong_flutter/function/toolsfun/levelcompletionprogresspagefun/sharelevelcompletionprogresspagefun.dart';
import 'package:chusearchsong_flutter/function/toolsfun/playerinfopagefun.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// 玩家概览卡片，宽度自适应：
/// 可用宽度不足 150 时改为上下堆叠布局；极窄时同步收缩内外边距与角色图，避免窄窗口溢出。
class PlayerOverviewCard extends StatelessWidget {
  const PlayerOverviewCard({super.key, required this.playerData});

  final Map<String, dynamic> playerData;

  static const double _minStackedWidth = 150;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final bool hasData = playerData.isNotEmpty;
    final num? rawRating = hasData ? playerData['rating'] as num? : null;
    final double rating = rawRating?.toDouble() ?? -1;
    final String name = hasData ? (playerData['name']?.toString() ?? '—') : '—';
    final String level = hasData ? '${playerData['level'] ?? ""}' : '—';
    final int reborncount = hasData ? playerData['reborn_count'] : 0;
    final dynamic trophy = hasData ? playerData['trophy'] : null;
    final String? trophyColor = trophy == null
        ? null
        : trophy['color']?.toString();
    final String trophyName = trophy == null
        ? '暂无称号'
        : (trophy['name']?.toString() ?? '暂无称号');

    return LayoutBuilder(
      builder: (context, outer) {
        final double outerPadding = outer.maxWidth < 200 ? 6 : 12;
        final double cardPadding = outer.maxWidth < 200 ? 10 : 16;
        final double contentWidth =
            outer.maxWidth - outerPadding * 2 - cardPadding * 2 - 2;
        final bool stacked = contentWidth < _minStackedWidth;
        final double gap = contentWidth < 200 ? 8 : 14;

        final double maxCharacter = contentWidth < 200
            ? 56
            : contentWidth < 250
            ? 72
            : 92;
        final double characterSize = contentWidth * 0.45 < maxCharacter
            ? contentWidth * 0.45
            : maxCharacter;

        final double nameFontSize = contentWidth < 200 ? 16 : 20;
        final double ratingFontSize = contentWidth < 200
            ? 22
            : contentWidth < 250
            ? 26
            : 30;

        final Widget info = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: nameFontSize,
                fontWeight: FontWeight.w700,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: _TrophyBadge(name: trophyName, color: trophyColor),
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Flexible(
                  flex: 3,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      rawRating == null ? '—' : rating.toStringAsFixed(2),
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: ratingFontSize,
                        height: 1,
                        fontWeight: FontWeight.w800,
                        color: rating < 0
                            ? cs.onSurfaceVariant
                            : ratingColor(rating: rating),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  flex: 2,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Text(
                      'TOTAL RATING',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 9,
                        letterSpacing: 1,
                        fontWeight: FontWeight.w600,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        );

        final Widget levelChip = FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: _LevelChip(cs: cs, level: level, reborncount: reborncount),
        );

        final Widget character = _CharacterImage(
          playerData: playerData,
          size: characterSize,
        );

        return Padding(
          padding: EdgeInsets.fromLTRB(outerPadding, 8, outerPadding, 4),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  cs.primaryContainer.withAlpha(165),
                  cs.surfaceContainerHigh.withAlpha(205),
                ],
              ),
              border: Border.all(
                color: cs.outlineVariant.withAlpha(50),
                width: 0.8,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(20),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Padding(
              padding: EdgeInsets.all(cardPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'PLAYER OVERVIEW',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      letterSpacing: 2,
                      fontWeight: FontWeight.w700,
                      color: cs.primary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (stacked) ...[
                    Row(
                      children: [
                        character,
                        const SizedBox(width: 6),
                        Flexible(child: levelChip),
                      ],
                    ),
                    const SizedBox(height: 10),
                    info,
                  ] else ...[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        character,
                        SizedBox(width: gap),
                        Expanded(child: info),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Align(alignment: Alignment.centerLeft, child: levelChip),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CharacterImage extends StatelessWidget {
  const _CharacterImage({required this.playerData, required this.size});

  final Map<String, dynamic> playerData;
  final double size;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final dynamic character = playerData['character'];
    final double iconSize = size / 2.3;
    final double radius = size * 0.22;

    if (character == null) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          color: cs.surface.withAlpha(70),
        ),
        child: Icon(
          Icons.person_rounded,
          size: iconSize,
          color: cs.onSurfaceVariant.withAlpha(120),
        ),
      );
    }

    final String url =
        'https://assets2.lxns.net/chunithm/character/${character['id']}.png';
    final Widget image = kIsWeb
        ? Image.network(
            url,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) =>
                Icon(Icons.person_rounded, size: iconSize),
          )
        : CachedNetworkImage(
            imageUrl: url,
            fit: BoxFit.contain,
            errorWidget: (context, error, stackTrace) =>
                Icon(Icons.person_rounded, size: iconSize),
          );

    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size > 80 ? 6 : 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        color: cs.surface.withAlpha(70),
        border: Border.all(color: cs.outlineVariant.withAlpha(40)),
      ),
      child: image,
    );
  }
}

class _TrophyBadge extends StatelessWidget {
  const _TrophyBadge({required this.name, required this.color});

  final String name;
  final String? color;

  @override
  Widget build(BuildContext context) {
    final Color trophyColor = returnTrophyColor(color);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: returnTrophyBackgroundColor(color),
        border: Border.all(color: trophyColor.withAlpha(150), width: 0.8),
      ),
      child: Text(
        name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 11,
          height: 1.3,
          fontWeight: FontWeight.w600,
          color: trophyColor,
          shadows: [Shadow(color: trophyColor.withAlpha(120), blurRadius: 4)],
        ),
      ),
    );
  }
}

class _LevelChip extends StatelessWidget {
  const _LevelChip({
    required this.cs,
    required this.level,
    required this.reborncount,
  });

  final ColorScheme cs;
  final String level;
  final int reborncount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: cs.surface.withAlpha(90),
        border: Border.all(color: cs.outlineVariant.withAlpha(50)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.workspace_premium_rounded, size: 14, color: cs.primary),
          const SizedBox(width: 4),
          Text(
            'LV. ${reborncount != 0 ? reborncount * 100 + (int.tryParse(level) ?? 0) : level}',
            maxLines: 1,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
