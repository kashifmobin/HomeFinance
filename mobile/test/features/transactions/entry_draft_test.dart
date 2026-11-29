import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/core/db/tables/ledger_enums.dart';
import 'package:home_ledger/core/money/currency.dart';
import 'package:home_ledger/features/accounts/domain/account_kind.dart';
import 'package:home_ledger/features/transactions/domain/entry_draft.dart';

EntryDraft draft({
  EntryType type = EntryType.expense,
  String amount = '150',
  String? account = 'cash',
  String? to,
  PurposeType purpose = PurposeType.spend,
  String note = '',
}) => EntryDraft(
  type: type,
  amountText: amount,
  currency: Currency.pkr,
  accountId: account,
  toAccountId: to,
  method: PayMethod.cash,
  purpose: purpose,
  occurredOn: DateTime(2026, 11, 29, 18, 30),
  note: note,
);

void main() {
  test('only amount and account are required; category may be empty', () {
    final input = draft().validate()!;
    expect(input.amount.minor, 15000);
    expect(input.categoryId, isNull);
    expect(input.note, isNull);
    expect(input.occurredOn, DateTime(2026, 11, 29));
  });

  test('amount errors', () {
    expect(draft(amount: ' ').errors(), {'amount': EntryFieldError.amountRequired});
    expect(draft(amount: 'abc').errors(), {'amount': EntryFieldError.amountInvalid});
    expect(draft(amount: '0').errors(), {'amount': EntryFieldError.amountNotPositive});
    expect(draft(amount: '-5').errors(), {'amount': EntryFieldError.amountNotPositive});
    expect(draft(amount: '1.005').errors(), {'amount': EntryFieldError.amountInvalid});
    expect(draft(amount: '۲,۵۰۰').validate()!.amount.minor, 250000);
  });

  test('account required, note capped and trimmed', () {
    expect(draft(account: null).errors(), {'account': EntryFieldError.accountRequired});
    expect(draft(note: 'x' * 501).errors(), {'note': EntryFieldError.noteTooLong});
    expect(draft(note: '  chai with Ali ').validate()!.note, 'chai with Ali');
  });

  test('purpose is kept for expenses and is spend for income', () {
    expect(draft(purpose: PurposeType.give).validate()!.purpose, PurposeType.give);
    expect(
      draft(type: EntryType.income, purpose: PurposeType.save).validate()!.purpose,
      PurposeType.spend,
    );
  });

  test('the method follows the account kind', () {
    expect(defaultMethodFor(AccountKind.jazzcash), PayMethod.jazzcash);
    expect(defaultMethodFor(AccountKind.easypaisa), PayMethod.easypaisa);
    expect(defaultMethodFor(AccountKind.bank), PayMethod.bankTransfer);
    expect(defaultMethodFor(AccountKind.card), PayMethod.card);
    expect(defaultMethodFor(AccountKind.gullak), PayMethod.cash);
    expect(defaultMethodFor(AccountKind.otherWallet), PayMethod.otherOnline);
  });

  test('isoDate pads', () => expect(isoDate(DateTime(2026, 3, 4)), '2026-03-04'));

  test('a transfer needs a different target; no category, purpose spend', () {
    expect(draft(type: EntryType.transfer).errors(), {
      'toAccount': EntryFieldError.toAccountRequired,
    });
    expect(draft(type: EntryType.transfer, to: 'cash').errors(), {
      'toAccount': EntryFieldError.sameAccount,
    });
    final input = EntryDraft(
      type: EntryType.transfer,
      amountText: '5000',
      currency: Currency.pkr,
      accountId: 'bank',
      toAccountId: 'cash',
      method: PayMethod.bankTransfer,
      purpose: PurposeType.give,
      occurredOn: DateTime(2026, 11, 29),
      categoryId: 'food',
    ).validate()!;
    expect((input.toAccountId, input.categoryId, input.purpose), ('cash', null, PurposeType.spend));
  });

  test('only transfers keep a target account', () {
    expect(draft(to: 'bank').validate()!.toAccountId, isNull);
  });
}
