import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/core/db/tables/ledger_enums.dart';
import 'package:home_ledger/core/money/currency.dart';
import 'package:home_ledger/core/money/money.dart';
import 'package:home_ledger/features/accounts/domain/account_draft.dart';
import 'package:home_ledger/features/accounts/domain/account_kind.dart';

AccountDraft draft({
  AccountKind kind = AccountKind.cash,
  String name = 'Cash',
  String opening = '',
  String provider = '',
  String last4 = '',
}) => AccountDraft(
  kind: kind,
  name: name,
  openingText: opening,
  currency: Currency.pkr,
  provider: provider,
  last4: last4,
);

void main() {
  group('AccountKind', () {
    test('JazzCash and Easypaisa are wallets with a fixed provider', () {
      expect(AccountKind.jazzcash.type, AccountType.wallet);
      expect(AccountKind.jazzcash.provider, 'JazzCash');
      expect(AccountKind.easypaisa.provider, 'Easypaisa');
    });

    test('every kind reads back from what it stores', () {
      for (final k in AccountKind.values) {
        expect(AccountKind.of(k.type, k.provider), k, reason: k.name);
      }
      expect(AccountKind.of(AccountType.wallet, 'SadaPay'), AccountKind.otherWallet);
      expect(AccountKind.of(AccountType.wallet, 'jazzcash'), AccountKind.jazzcash);
    });
  });

  group('AccountDraft', () {
    test('an empty opening balance is zero; names are trimmed', () {
      final input = draft(name: '  Wallet cash ').validate()!;
      expect(input.name, 'Wallet cash');
      expect(input.opening, const Money.zero(Currency.pkr));
    });

    test('parses amounts digit by digit, including Urdu digits and lakh grouping', () {
      expect(draft(opening: '1,25,000.50').validate()!.opening.minor, 12500050);
      expect(draft(opening: '۱۵۰۰').validate()!.opening.minor, 150000);
      expect(draft(opening: '-2500').validate()!.opening.minor, -250000);
    });

    test('reports field errors', () {
      expect(draft(name: '   ').errors(), {'name': AccountFieldError.nameRequired});
      expect(draft(name: 'x' * 61).errors(), {'name': AccountFieldError.nameTooLong});
      expect(draft(opening: '12abc').errors(), {'opening': AccountFieldError.amountInvalid});
      expect(draft(opening: '1.234').errors(), {'opening': AccountFieldError.amountInvalid});
      expect(draft(kind: AccountKind.card, last4: '12a4').errors(), {
        'last4': AccountFieldError.last4Invalid,
      });
      expect(draft(name: '').validate(), isNull);
    });

    test('last 4 digits: bank and card only, Urdu digits become ASCII', () {
      expect(draft(kind: AccountKind.bank, last4: '۱۲۳۴').validate()!.last4, '1234');
      expect(draft(kind: AccountKind.card, last4: '').validate()!.last4, isNull);
      // Ignored (not an error) for kinds without a number.
      expect(draft(kind: AccountKind.cash, last4: 'abc').validate()!.last4, isNull);
    });

    test('provider: fixed for JazzCash/Easypaisa, typed for bank, none for cash', () {
      expect(draft(kind: AccountKind.jazzcash, provider: 'x').validate()!.provider, 'JazzCash');
      expect(draft(kind: AccountKind.bank, provider: ' HBL ').validate()!.provider, 'HBL');
      expect(draft(kind: AccountKind.bank).validate()!.provider, isNull);
      expect(draft(provider: 'HBL').validate()!.provider, isNull);
    });
  });
}
