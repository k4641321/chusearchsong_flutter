import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../function/toolsfun/faulttoterantcomputationfun.dart';

class FaulttoterantcomputationPage extends StatefulWidget {
  final int totaltap;
  const FaulttoterantcomputationPage({super.key, required this.totaltap});

  @override
  State<FaulttoterantcomputationPage> createState() =>
      _FaulttoterantcomputationPageState();
}

class _FaulttoterantcomputationPageState
    extends State<FaulttoterantcomputationPage> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _textfieldController = TextEditingController();

  List<FaultToleranceResult> _results = const [];
  bool _countdown = false;
  FaultToleranceMode _mode = FaultToleranceMode.modern;
  int _total = 0;

  @override
  void initState() {
    super.initState();
    if (widget.totaltap > 0) {
      _total = widget.totaltap;
      _textfieldController.text = widget.totaltap.toString();
      _results = calculate(total: _total, countdown: _countdown, mode: _mode);
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _textfieldController.dispose();
    super.dispose();
  }

  void _runCalculation() {
    FocusScope.of(context).unfocus();
    final int total = int.tryParse(_textfieldController.text.trim()) ?? 0;
    if (total <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('你看看你输的什么东西'),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
      return;
    }
    setState(() {
      _total = total;
      _results = calculate(total: total, countdown: _countdown, mode: _mode);
    });
  }

  void _recalculate({bool? countdown, FaultToleranceMode? mode}) {
    setState(() {
      _countdown = countdown ?? _countdown;
      _mode = mode ?? _mode;
      if (_results.isNotEmpty) {
        _results = calculate(total: _total, countdown: _countdown, mode: _mode);
      }
    });
  }

  void _onModeChanged(FaultToleranceMode mode) {
    if (mode == _mode) {
      return;
    }
    _recalculate(mode: mode);
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        titleSpacing: 20,
        title: Text(
          '容错计算',
          style: TextStyle(
            fontSize: 20,
            height: 1.2,
            fontWeight: FontWeight.w700,
            color: cs.onSurface,
          ),
        ),
      ),
      body: Scrollbar(
        controller: _scrollController,
        child: SingleChildScrollView(
          controller: _scrollController,
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildNotice(cs),
              const SizedBox(height: 12),
              _buildInputCard(cs),
              const SizedBox(height: 12),
              _buildResultCard(cs),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNotice(ColorScheme cs) {
    final bool modern = _mode == FaultToleranceMode.modern;
    final List<(String, String)> tips = [
      ('1 Miss', '≈ 2 ATTACK ≈ 146 JUSTICE'),
      (
        '素点',
        modern
            ? '1000000 ÷ 音符总量，JC 记 1.01 素点、A 记 0.5 素点'
            : '10000 ÷ 音符总量（旧版写法的分母），J 容错会被放大约 100 倍',
      ),
      ('M / A / J', 'Miss / Attack / Justice'),
      ('误差', '结果小数位数不同，可能有 1 个误差'),
      ('免责', '作者数学烂，此工具不能保证计算的准确性'),
    ];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: cs.primary.withAlpha(16),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cs.primary.withAlpha(40), width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline_rounded, size: 15, color: cs.primary),
              const SizedBox(width: 6),
              Text(
                '换算提示',
                style: TextStyle(
                  fontSize: 12,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                  color: cs.primary,
                ),
              ),
              const SizedBox(width: 6),
              _formulaTag(cs, modern),
            ],
          ),
          const SizedBox(height: 6),
          for (final (String label, String desc) in tips)
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 11,
                      height: 1.35,
                      fontWeight: FontWeight.w700,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      desc,
                      style: TextStyle(
                        fontSize: 11,
                        height: 1.35,
                        fontWeight: FontWeight.w500,
                        color: cs.onSurfaceVariant.withAlpha(210),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _formulaTag(ColorScheme cs, bool modern) {
    final Color color = modern ? cs.primary : cs.tertiary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: color.withAlpha(30),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        modern ? '新版公式' : '旧版公式',
        style: TextStyle(
          fontSize: 9.5,
          height: 1.4,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }

  Widget _buildInputCard(ColorScheme cs) {
    return _sectionCard(
      cs,
      icon: Icons.queue_music_rounded,
      title: '音符总量',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _textfieldController,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(7),
            ],
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _runCalculation(),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            decoration: InputDecoration(
              isDense: true,
              hintText: '例如 1234',
              prefixIcon: Icon(
                Icons.music_note_rounded,
                size: 20,
                color: cs.primary,
              ),
              suffixIcon: _textfieldController.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: '清空',
                      icon: Icon(
                        Icons.cancel_rounded,
                        size: 18,
                        color: cs.onSurfaceVariant.withAlpha(160),
                      ),
                      onPressed: () {
                        _textfieldController.clear();
                        setState(() {
                          _results = const [];
                          _total = 0;
                        });
                      },
                    ),
              filled: true,
              fillColor: cs.surfaceContainerLowest.withAlpha(120),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 14,
              ),
              border: _inputBorder(cs, cs.outlineVariant.withAlpha(90)),
              enabledBorder: _inputBorder(cs, cs.outlineVariant.withAlpha(90)),
              focusedBorder: _inputBorder(cs, cs.primary, width: 1.2),
            ),
          ),
          const SizedBox(height: 10),
          _buildModeSelector(cs),
          const SizedBox(height: 10),
          Material(
            color: cs.surfaceContainerHighest.withAlpha(80),
            borderRadius: BorderRadius.circular(14),
            clipBehavior: Clip.antiAlias,
            child: SwitchListTile(
              value: _countdown,
              onChanged: (bool value) => _recalculate(countdown: value),
              dense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              visualDensity: VisualDensity.compact,
              title: const Text(
                '将结果全部减 1',
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.2,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                '已失误一次：M / A 各减 1，J 减 146',
                style: TextStyle(
                  fontSize: 10.5,
                  height: 1.3,
                  fontWeight: FontWeight.w500,
                  color: cs.onSurfaceVariant,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _runCalculation,
              icon: const Icon(Icons.auto_awesome_rounded, size: 18),
              label: const Text('计算容错'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                textStyle: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModeSelector(ColorScheme cs) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withAlpha(80),
        borderRadius: BorderRadius.circular(14),
      ),
      child: SegmentedButton<FaultToleranceMode>(
        style: SegmentedButton.styleFrom(
          backgroundColor: Colors.transparent,
          foregroundColor: cs.onSurfaceVariant,
          selectedBackgroundColor: cs.primary,
          selectedForegroundColor: cs.onPrimary,
          side: BorderSide.none,
          visualDensity: VisualDensity.compact,
          textStyle: const TextStyle(
            fontSize: 12.5,
            height: 1.2,
            fontWeight: FontWeight.w700,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        showSelectedIcon: false,
        segments: const [
          ButtonSegment(
            value: FaultToleranceMode.modern,
            icon: Icon(Icons.bolt_rounded, size: 15),
            label: Text('新版计算'),
          ),
          ButtonSegment(
            value: FaultToleranceMode.legacy,
            icon: Icon(Icons.history_rounded, size: 15),
            label: Text('旧版计算'),
          ),
        ],
        selected: {_mode},
        onSelectionChanged: (Set<FaultToleranceMode> selection) {
          _onModeChanged(selection.first);
        },
      ),
    );
  }

  Widget _buildResultCard(ColorScheme cs) {
    return _sectionCard(
      cs,
      icon: Icons.workspace_premium_rounded,
      title: '各评级容错',
      trailing: _results.isEmpty
          ? null
          : _badge(
              cs,
              '$_total 音符 · 素点 ${justicePointFor(total: _total, mode: _mode).toStringAsFixed(2)}',
              muted: _mode == FaultToleranceMode.legacy,
            ),
      child: _results.isEmpty
          ? _buildEmptyState(cs)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '以下为各评级最多可出现的失误数量',
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.3,
                    fontWeight: FontWeight.w500,
                    color: cs.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                for (final FaultToleranceResult result in _results)
                  _buildResultTile(cs, result),
              ],
            ),
    );
  }

  Widget _buildEmptyState(ColorScheme cs) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 12),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withAlpha(60),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cs.outlineVariant.withAlpha(40), width: 0.8),
      ),
      child: Column(
        children: [
          Icon(
            Icons.straighten_rounded,
            size: 26,
            color: cs.onSurfaceVariant.withAlpha(120),
          ),
          const SizedBox(height: 8),
          Text(
            '输入音符总量后点击「计算容错」',
            style: TextStyle(
              fontSize: 12,
              height: 1.3,
              fontWeight: FontWeight.w600,
              color: cs.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultTile(ColorScheme cs, FaultToleranceResult result) {
    final Color gradeColor = _gradeColor(result.grade, cs.brightness);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withAlpha(70),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outlineVariant.withAlpha(40), width: 0.8),
      ),
      child: Row(
        children: [
          Container(
            width: 58,
            padding: const EdgeInsets.symmetric(vertical: 7),
            decoration: BoxDecoration(
              color: gradeColor.withAlpha(30),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: gradeColor.withAlpha(70), width: 0.8),
            ),
            child: Text(
              result.grade,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                height: 1.2,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.2,
                color: gradeColor,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Row(
              children: [
                _buildMetric(
                  label: 'M',
                  hint: '最多可出现的 Miss 数量',
                  value: result.miss,
                  color: cs.error,
                ),
                _buildMetric(
                  label: 'A',
                  hint: '最多可出现的 Attack 数量',
                  value: result.attack,
                  color: cs.tertiary,
                ),
                _buildMetric(
                  label: 'J',
                  hint: '最多可出现的 Justice 数量',
                  value: result.justice,
                  color: cs.primary,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetric({
    required String label,
    required String hint,
    required int value,
    required Color color,
  }) {
    return Expanded(
      child: Tooltip(
        message: hint,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
              decoration: BoxDecoration(
                color: color.withAlpha(26),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 9.5,
                  height: 1.4,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                  color: color,
                ),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              '$value',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15.5,
                height: 1.1,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionCard(
    ColorScheme cs, {
    required IconData icon,
    required String title,
    Widget? trailing,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHigh.withAlpha(150),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cs.outlineVariant.withAlpha(40), width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: cs.primary.withAlpha(28),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, size: 16, color: cs.primary),
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14.5,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 8),
                Flexible(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: trailing,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _badge(ColorScheme cs, String text, {bool muted = false}) {
    final Color color = muted ? cs.tertiary : cs.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withAlpha(30),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 10,
          height: 1.2,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }

  OutlineInputBorder _inputBorder(
    ColorScheme cs,
    Color color, {
    double width = 0.8,
  }) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  /// 沿用项目内的评级配色（SSS+ 紫 → SS 粉 → S 黄绿），
  /// 再按明暗主题调整亮度，保证文字可读。
  Color _gradeColor(String grade, Brightness brightness) {
    final Color base = switch (grade) {
      'SSS+' => Colors.deepPurple,
      'SSS' => Colors.purple,
      'SS+' => Colors.pink,
      'SS' => Colors.pinkAccent,
      'S+' => Colors.lightGreen,
      'S' => Colors.lime,
      _ => Colors.orange,
    };
    final HSLColor hsl = HSLColor.fromColor(base);
    final double lightness = brightness == Brightness.light
        ? hsl.lightness.clamp(0.0, 0.40).toDouble()
        : hsl.lightness.clamp(0.66, 1.0).toDouble();
    return hsl.withLightness(lightness).toColor();
  }
}
