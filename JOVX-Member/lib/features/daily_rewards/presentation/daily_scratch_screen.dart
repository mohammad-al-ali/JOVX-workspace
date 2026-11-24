import 'daily_prizes_screen.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/daily_rewards_repository.dart';
import '../domain/daily_reward_models.dart';
import '../../../core/brand/jovx_mark.dart';
import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/widgets/jovx_snack.dart';

class DailyScratchScreen extends StatefulWidget {
  final DailyRewardClaim claim;
  final DailyRewardsRepository repository;
  final VoidCallback onDone;
  final ValueChanged<DailyRewardClaim>? onRevealed;
  const DailyScratchScreen({
    super.key,
    required this.claim,
    required this.repository,
    required this.onDone,
    this.onRevealed,
  });
  @override
  State<DailyScratchScreen> createState() => _DailyScratchScreenState();
}

class _DailyScratchScreenState extends State<DailyScratchScreen>
    with SingleTickerProviderStateMixin {
  final Set<int> cells = <int>{};
  final List<Offset> points = <Offset>[];
  bool revealing = false, revealed = false, failed = false;
  late DailyRewardClaim claim = widget.claim;
  late final AnimationController celebration = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  );
  static const cols = 14, rows = 18;

  @override
  void dispose() {
    celebration.dispose();
    super.dispose();
  }

  void scratch(Offset p, Size size) {
    if (revealing || revealed || size.width <= 0 || size.height <= 0) return;
    points.add(p);
    final cx = (p.dx / size.width * cols).floor().clamp(0, cols - 1),
        cy = (p.dy / size.height * rows).floor().clamp(0, rows - 1);
    for (int y = math.max(0, cy - 1); y <= math.min(rows - 1, cy + 1); y++)
      for (int x = math.max(0, cx - 1); x <= math.min(cols - 1, cx + 1); x++)
        cells.add(y * cols + x);
    setState(() {});
    if (cells.length / (cols * rows) >= .58) _reveal();
  }

  Future<void> _reveal() async {
    if (revealing || revealed) return;
    setState(() {
      revealing = true;
      failed = false;
    });
    HapticFeedback.mediumImpact();
    try {
      final confirmed = await widget.repository
          .reveal(claim.id)
          .timeout(const Duration(seconds: 15));
      if (!mounted) return;
      if (!confirmed.revealed) throw StateError('Reward reveal not confirmed');
      setState(() {
        claim = confirmed;
        revealed = true;
        revealing = false;
      });
      if (claim.reward.type != 'no_win') celebration.forward(from: 0);
      HapticFeedback.heavyImpact();
      widget.onRevealed?.call(confirmed);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        revealing = false;
        failed = true;
      });
      showJovxSnack(context, 'تعذر تأكيد الهدية. اضغط إعادة المحاولة.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress = (cells.length / (cols * rows) / .58)
        .clamp(0.0, 1.0)
        .toDouble();
    return PopScope(
      canPop: !revealing,
      child: Material(
        color: JovxColors.softWhite,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: revealing
                          ? null
                          : () => Navigator.maybePop(context),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: JovxColors.evergreen,
                      ),
                    ),
                    const Spacer(),
                    const JovxWordmark(),
                    const Spacer(),
                    const SizedBox(width: 48),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  revealed
                      ? (claim.reward.type == 'no_win'
                            ? 'حظ أوفر، حاول المرة القادمة'
                            : 'مبروك! هذه هديتك اليوم')
                      : 'مكافأتك اليومية',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w600,
                    color: JovxColors.evergreen,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  revealed
                      ? (claim.reward.type == 'no_win'
                            ? 'لم تفز اليوم. يمكنك المحاولة غدًا.'
                            : 'تم تأكيد المكافأة')
                      : 'امسح البطاقة بإصبعك واكشف هديتك',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    color: JovxColors.gray,
                  ),
                ),
                const SizedBox(height: 18),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final width = math.min(
                        constraints.maxWidth,
                        constraints.maxHeight * .86,
                      );
                      final height = width / .86;
                      final size = Size(width, height);
                      return Center(
                        child: AnimatedBuilder(
                          animation: celebration,
                          builder: (context, child) => Transform.scale(
                            scale: revealed
                                ? 1 +
                                      .025 *
                                          math.sin(celebration.value * math.pi)
                                : 1,
                            child: child,
                          ),
                          child: SizedBox(
                            width: width,
                            height: height,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(26),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  ExcludeSemantics(
                                    excluding: !revealed,
                                    child: _RewardFace(
                                      reward: claim.reward,
                                      revealed: revealed,
                                    ),
                                  ),
                                  if (!revealed)
                                    Semantics(
                                      label: 'امسح بطاقة المكافأة',
                                      child: GestureDetector(
                                        key: const ValueKey(
                                          'daily-scratch-surface',
                                        ),
                                        behavior: HitTestBehavior.opaque,
                                        onPanStart: (d) =>
                                            scratch(d.localPosition, size),
                                        onPanUpdate: (d) =>
                                            scratch(d.localPosition, size),
                                        child: CustomPaint(
                                          painter: _ScratchPainter(points),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 18),
                if (revealed && ['gift', 'coupon'].contains(claim.reward.type))
                  TextButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const DailyPrizesScreen(),
                      ),
                    ),
                    icon: const Icon(Icons.redeem),
                    label: const Text('تفاصيل الجائزة واستلامها'),
                  ),
                if (revealing)
                  const Padding(
                    padding: EdgeInsets.all(10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        SizedBox(width: 10),
                        Text('جار تأكيد الهدية…'),
                      ],
                    ),
                  )
                else if (revealed || failed)
                  FilledButton(
                    onPressed: revealed ? widget.onDone : _reveal,
                    style: FilledButton.styleFrom(
                      backgroundColor: JovxColors.evergreen,
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(revealed ? 'تم' : 'إعادة المحاولة'),
                  )
                else ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(JovxRadii.xs),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 5,
                      color: JovxColors.emerald,
                      backgroundColor: JovxColors.mintSoft,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'امسح نحو 60% من البطاقة',
                    style: TextStyle(fontSize: 12, color: JovxColors.gray),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RewardFace extends StatelessWidget {
  final DailyReward reward;
  final bool revealed;
  const _RewardFace({required this.reward, required this.revealed});
  @override
  Widget build(BuildContext context) {
    final label = reward.type == 'points'
        ? '+${reward.points} نقطة'
        : reward.name;
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [JovxColors.emerald, JovxColors.evergreen],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: 260,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 112,
                    height: 112,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: JovxColors.warmAccent, width: 5),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: .18),
                          blurRadius: 18,
                        ),
                      ],
                    ),
                    child: Center(
                      child: Icon(
                        reward.type == 'no_win'
                            ? Icons.sentiment_neutral_rounded
                            : Icons.workspace_premium_rounded,
                        size: 58,
                        color: JovxColors.warmAccent,
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 34,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    reward.type == 'points'
                        ? (revealed
                              ? 'تمت إضافتها إلى رصيد نقاطك'
                              : 'اكشف الهدية لتأكيدها')
                        : reward.description.isEmpty
                        ? 'هدية JOVX اليومية'
                        : reward.description,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: .78),
                      fontSize: 14,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (reward.type != 'no_win')
                    _RarityChip(rarity: reward.rarity),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RarityChip extends StatelessWidget {
  final String rarity;
  const _RarityChip({required this.rarity});
  @override
  Widget build(BuildContext context) {
    final text = switch (rarity) {
      'legendary' => 'أسطورية',
      'epic' => 'مميزة جدًا',
      'rare' => 'نادرة',
      _ => 'هدية اليوم',
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(JovxRadii.pill),
        border: Border.all(color: JovxColors.warmAccent.withValues(alpha: .7)),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Color(0xFFFFE4A1),
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _ScratchPainter extends CustomPainter {
  final List<Offset> points;
  _ScratchPainter(this.points);
  @override
  void paint(Canvas canvas, Size size) {
    canvas.saveLayer(Offset.zero & size, Paint());
    final bg = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [JovxColors.warmSoft, Color(0xFFB9B09E), JovxColors.warmSoft],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, bg);
    final coin = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..color = JovxColors.warmAccent.withValues(alpha: .85);
    canvas.drawOval(
      Rect.fromCenter(
        center: size.center(Offset.zero),
        width: size.width * .62,
        height: size.width * .62,
      ),
      coin,
    );
    final erase = Paint()
      ..blendMode = BlendMode.clear
      ..strokeWidth = 46
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (int i = 1; i < points.length; i++)
      canvas.drawLine(points[i - 1], points[i], erase);
    for (final p in points) canvas.drawCircle(p, 23, erase);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ScratchPainter old) => true;
}
