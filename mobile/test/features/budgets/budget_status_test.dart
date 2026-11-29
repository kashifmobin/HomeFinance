import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/core/money/currency.dart';
import 'package:home_ledger/core/money/money.dart';
import 'package:home_ledger/features/budgets/domain/budget_status.dart';

Money rs(int rupees) => Money.minor(rupees * 100, Currency.pkr);
BudgetStatus st(int spent, int limit) => BudgetStatus.of(rs(spent), rs(limit));

void main() {
  test('under 80% / 80–100% / over (exactly 80% and 100% are "near")', () {
    expect(st(0, 1000).level, BudgetLevel.ok);
    expect(st(799, 1000).level, BudgetLevel.ok);
    expect(st(800, 1000).level, BudgetLevel.near);
    expect(st(1000, 1000).level, BudgetLevel.near);
    expect(st(1001, 1000).level, BudgetLevel.over);
  });

  test('no rounding up into "near": Rs 7,999.99 of Rs 10,000 is under', () {
    final s = BudgetStatus.of(Money.minor(799999, Currency.pkr), rs(10000));
    expect(s.level, BudgetLevel.ok);
    expect(s.percent, 80); // shown rounded, but the state uses exact integers
  });

  test('left, over by, percent and bar', () {
    expect((st(850, 1000).left, st(850, 1000).percent), (rs(150), 85));
    expect((st(1200, 1000).overBy, st(1200, 1000).left), (rs(200), rs(0)));
    expect(st(1200, 1000).percent, 120);
    expect(st(1200, 1000).barFraction, 1.0);
    expect(st(250, 1000).barFraction, 0.25);
  });

  test('a zero budget is not a budget', () {
    expect(() => st(1, 0), throwsArgumentError);
  });

  test('after saving, report the worse of category and total', () {
    expect(worstAfterSave(category: st(100, 1000), total: st(100, 1000)), isNull);
    expect(worstAfterSave(category: st(900, 1000), total: st(100, 1000))?.isTotal, isFalse);
    final w = worstAfterSave(category: st(900, 1000), total: st(1100, 1000))!;
    expect((w.isTotal, w.status.level), (true, BudgetLevel.over));
    // Same level: the higher percent wins.
    expect(worstAfterSave(category: st(850, 1000), total: st(950, 1000))?.isTotal, isTrue);
    expect(worstAfterSave(), isNull);
  });
}
