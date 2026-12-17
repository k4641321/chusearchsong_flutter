import "package:chusearchsong_flutter/function/commonfun.dart";
import "package:flutter/material.dart";
import "package:url_launcher/url_launcher.dart";

/// 构建更新日志列表项。
List<Widget> buildChunithmNewsChildren({required List news}) {
  return [
    for (final item in news)
      if (item is Map)
        ChunithmNewsCard(
          title: '${item['title'] ?? ''}'.trim(),
          date: '${item['date'] ?? ''}'.trim(),
          desc: '${item['desc'] ?? ''}'.trim(),
          thumbnail: '${item['thumbnail'] ?? ''}'.trim(),
          permalink: '${item['permalink'] ?? ''}'.trim(),
        ),
  ];
}

class ChunithmNewsCard extends StatelessWidget {
  const ChunithmNewsCard({
    super.key,
    required this.title,
    required this.date,
    required this.desc,
    required this.thumbnail,
    required this.permalink,
  });

  final String title;
  final String date;
  final String desc;
  final String thumbnail;
  final String permalink;

  Future<void> _openLink(BuildContext context) async {
    if (permalink.isEmpty) return;
    final uri = Uri.tryParse(permalink);
    if (uri == null) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        messenger?.showSnackBar(const SnackBar(content: Text('无法打开链接')));
      }
    } catch (e) {
      messenger?.showSnackBar(const SnackBar(content: Text('无法打开链接')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final bool showDesc = desc.isNotEmpty && desc != title;
    final bool openable = permalink.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 5, 16, 5),
      child: Material(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: openable ? () => _openLink(context) : null,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildThumbnail(cs),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          height: 1.32,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (showDesc) ...[
                        const SizedBox(height: 4),
                        Text(
                          desc,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            height: 1.35,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(
                            Icons.calendar_today_rounded,
                            size: 12,
                            color: cs.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              date,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ),
                          if (openable)
                            Icon(
                              Icons.open_in_new_rounded,
                              size: 14,
                              color: cs.primary.withAlpha(190),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildThumbnail(ColorScheme cs) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 104,
        height: 78,
        child: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [cs.primaryContainer, cs.secondaryContainer],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Icon(
                Icons.campaign_outlined,
                size: 26,
                color: cs.onPrimaryContainer.withAlpha(120),
              ),
            ),
            if (thumbnail.isNotEmpty)
              buildImageWidget(
                url: thumbnail,
                fit: BoxFit.cover,
                errorWidget: const SizedBox.shrink(),
              ),
          ],
        ),
      ),
    );
  }
}
