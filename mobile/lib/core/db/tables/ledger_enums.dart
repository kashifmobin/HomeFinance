import 'package:drift/drift.dart';

/// Enum values stored as the same text the server uses (DATA_MODEL.md Postgres enums), so rows
/// sync without mapping. Single-word values use their Dart name; [PayMethod] needs snake_case.

/// `account_type`.
enum AccountType { cash, bank, wallet, card, gullak, other }

/// `txn_type`. `adjustment` is the only type whose amount may be negative (reconciliation).
enum TxnType { expense, income, transfer, adjustment }

/// A category is for expenses or for income (the `kind in ('expense','income')` check).
enum CategoryKind { expense, income }

/// `purpose_type`: spent / saved / charity (TXN-11).
enum PurposeType { spend, save, give }

/// `visibility` (TXN-12; family sharing arrives in Phase 3).
enum Visibility { private, family }

/// `pay_method` (TXN-04). `other` may carry a name the person typed (`method_label`).
/// New values are appended to the Postgres enum by migration; never rename a stored value.
enum PayMethod {
  cash('cash'),
  card('card'),
  cardOnline('card_online'),
  bankTransfer('bank_transfer'),
  raast('raast'),
  jazzcash('jazzcash'),
  easypaisa('easypaisa'),
  nayapay('nayapay'),
  sadapay('sadapay'),
  otherOnline('other_online'),
  other('other');

  const PayMethod(this.dbValue);

  /// The value stored in the database and sent to the API.
  final String dbValue;
}

/// Stores [PayMethod] as its [PayMethod.dbValue].
class PayMethodConverter extends TypeConverter<PayMethod, String> {
  const PayMethodConverter();

  @override
  PayMethod fromSql(String fromDb) => PayMethod.values.firstWhere(
    (m) => m.dbValue == fromDb,
    orElse: () => throw ArgumentError.value(fromDb, 'pay_method'),
  );

  @override
  String toSql(PayMethod value) => value.dbValue;
}
