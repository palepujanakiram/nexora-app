import 'package:material_ui/material_ui.dart';

import '../../../../common/domain/entities/levels_page.dart';
import '../../model/recommendation_idea.dart';
import '../recommendation_style.dart';

/// One recommendation: when it was published, the contract, premium,
/// stop / entry / target, and the Buy or Sell call.
class LevelCard extends StatelessWidget {
  const LevelCard({
    super.key,
    required this.level,
    this.onTrade,
    this.trading = false,
  });

  final LevelReading level;

  /// Buy or Sell. Null leaves the pill as a label.
  final VoidCallback? onTrade;

  /// True while this card's order is being confirmed or sent.
  final bool trading;

  static const _dash = '—';

  @override
  Widget build(BuildContext context) {
    final style = RecommendationStyle.of(context);
    final idea = RecommendationIdea.from(level);
    final created = idea.created;
    final price = idea.price;
    final showCall = idea.potential != null || idea.buy != null;

    return Container(
      key: const Key('level-card'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: style.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: style.border),
        boxShadow: style.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: style.border)),
            ),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Expanded(
                    child: created == null
                        ? const SizedBox.shrink()
                        : Text(
                            created,
                            style: TextStyle(
                              color: style.tertiary,
                              fontSize: 12,
                            ),
                          ),
                  ),
                  Text(
                    'Srisarni Desk',
                    style: TextStyle(
                      color: style.secondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.info_outline, size: 16, color: style.tertiary),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      idea.title,
                      style: TextStyle(
                        color: style.text,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (idea.subtitle.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        idea.subtitle,
                        style: TextStyle(color: style.secondary, fontSize: 12),
                      ),
                    ],
                  ],
                ),
              ),
              if (price != null)
                Text(
                  price,
                  style: TextStyle(
                    color: _tone(style, idea.buy),
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Figure(
                'Stop-loss',
                idea.stop ?? _dash,
                style,
                align: CrossAxisAlignment.start,
              ),
              _Figure(
                'Entry price',
                idea.entry ?? _dash,
                style,
                align: CrossAxisAlignment.center,
              ),
              _Figure(
                'Target',
                idea.target ?? _dash,
                style,
                align: CrossAxisAlignment.end,
              ),
            ],
          ),
          if (showCall) ...[
            const SizedBox(height: 12),
            _Call(
              idea: idea,
              style: style,
              onTrade: onTrade,
              trading: trading,
              levelId: level.id,
            ),
          ],
        ],
      ),
    );
  }

  static Color _tone(RecommendationStyle style, bool? buy) => switch (buy) {
    true => style.positive,
    false => style.negative,
    null => style.text,
  };
}

class _Figure extends StatelessWidget {
  const _Figure(this.label, this.value, this.style, {required this.align});

  final String label;
  final String value;
  final RecommendationStyle style;
  final CrossAxisAlignment align;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      crossAxisAlignment: align,
      children: [
        Text(label, style: TextStyle(color: style.tertiary, fontSize: 12)),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: style.text,
            fontSize: 14,
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    ),
  );
}

class _Call extends StatelessWidget {
  const _Call({
    required this.idea,
    required this.style,
    required this.onTrade,
    required this.trading,
    required this.levelId,
  });

  final RecommendationIdea idea;
  final RecommendationStyle style;
  final VoidCallback? onTrade;
  final bool trading;
  final String levelId;

  @override
  Widget build(BuildContext context) {
    final buy = idea.buy;
    final up = buy ?? idea.potentialUp;
    final potential = idea.potential;
    final tint = up ? style.positiveTint : style.negativeTint;
    final tone = (potential != null && idea.potentialUp)
        ? style.positive
        : style.negative;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: style.muted,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: tint,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              up
                  ? Icons.keyboard_double_arrow_up
                  : Icons.keyboard_double_arrow_down,
              size: 20,
              color: up ? style.positive : style.negative,
            ),
          ),
          const SizedBox(width: 8),
          if (potential != null)
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    potential,
                    style: TextStyle(
                      color: tone,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    'Potential',
                    style: TextStyle(color: style.tertiary, fontSize: 12),
                  ),
                ],
              ),
            )
          else
            const Spacer(),
          if (buy != null)
            _TradeButton(
              label: buy ? 'Buy' : 'Sell',
              color: buy ? style.positive : style.negative,
              onFill: style.onFill,
              onPressed: onTrade,
              trading: trading,
              levelId: levelId,
            ),
        ],
      ),
    );
  }
}

class _TradeButton extends StatelessWidget {
  const _TradeButton({
    required this.label,
    required this.color,
    required this.onFill,
    required this.onPressed,
    required this.trading,
    required this.levelId,
  });

  final String label;
  final Color color;
  final Color onFill;
  final VoidCallback? onPressed;
  final bool trading;
  final String levelId;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !trading;
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        key: Key('recommendation-trade-$levelId'),
        onTap: enabled ? onPressed : null,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: trading
              ? SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: onFill,
                  ),
                )
              : Text(
                  label,
                  style: TextStyle(
                    color: onFill,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
        ),
      ),
    );
  }
}
