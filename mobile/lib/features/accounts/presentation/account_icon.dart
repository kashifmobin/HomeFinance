import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens/colors.dart';
import '../domain/account_kind.dart';

/// The mark shown next to an account. Gullak accounts get the [GullakGlyph]; the others use
/// plain outline icons (no bank or wallet brand logos).
class AccountIcon extends StatelessWidget {
  const AccountIcon(this.kind, {super.key, this.size = 40});

  final AccountKind kind;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final iconSize = size * 0.55;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: colors.surfaceSunken, shape: BoxShape.circle),
        child: switch (kind) {
          AccountKind.gullak => GullakGlyph(size: iconSize * 1.1),
          AccountKind.cash => Icon(Icons.payments_outlined, size: iconSize, color: colors.ink),
          AccountKind.bank => Icon(
            Icons.account_balance_outlined,
            size: iconSize,
            color: colors.ink,
          ),
          AccountKind.card => Icon(Icons.credit_card, size: iconSize, color: colors.ink),
          AccountKind.jazzcash ||
          AccountKind.easypaisa ||
          AccountKind.nayapay ||
          AccountKind.sadapay ||
          AccountKind.otherWallet => Icon(
            Icons.account_balance_wallet_outlined,
            size: iconSize,
            color: colors.ink,
          ),
        },
      ),
    );
  }
}

/// A gullak (گلک): a round terracotta clay money pot with a knob on top, a coin slot and
/// painted bands. Original drawing (CLAUDE.md "Design"); never a pig.
class GullakGlyph extends StatelessWidget {
  const GullakGlyph({super.key, this.size = 24});

  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: const _GullakPainter());
}

class _GullakPainter extends CustomPainter {
  const _GullakPainter();

  static const _clay = Color(0xFFB4542E);
  static const _clayDark = Color(0xFF7A3418);
  static const _pink = Color(0xFFE2558C);
  static const _yellow = Color(0xFFF2C230);
  static const _green = Color(0xFF3E9B5A);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final body = Path()..addOval(const Rect.fromLTRB(3, 6.5, 21, 22));
    final fill = Paint()..color = _clay;

    // Foot, body, knob.
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTRB(8.5, 20.5, 15.5, 23), const Radius.circular(1)),
      Paint()..color = _clayDark,
    );
    canvas.drawPath(body, fill);
    canvas.drawCircle(const Offset(12, 5.2), 2.4, fill);

    // Painted bands, clipped to the pot.
    canvas.save();
    canvas.clipPath(body);
    for (final (y, color) in [(13.0, _pink), (15.8, _yellow), (18.6, _green)]) {
      canvas.drawRect(Rect.fromLTRB(0, y, 24, y + 1.6), Paint()..color = color);
    }
    canvas.restore();

    // Coin slot.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(9.2, 8.8, 14.8, 10.2),
        const Radius.circular(0.7),
      ),
      Paint()..color = _clayDark,
    );
  }

  @override
  bool shouldRepaint(_GullakPainter oldDelegate) => false;
}
