import '../../../core/db/tables/ledger_enums.dart';

/// The account choices people pick from (ACC-01). JazzCash, Easypaisa, NayaPay and SadaPay are
/// first-class, so they get their own choice; in the database they are `wallet` accounts with a provider.
enum AccountKind {
  cash(AccountType.cash),
  bank(AccountType.bank),
  jazzcash(AccountType.wallet, provider: 'JazzCash'),
  easypaisa(AccountType.wallet, provider: 'Easypaisa'),
  nayapay(AccountType.wallet, provider: 'NayaPay'),
  sadapay(AccountType.wallet, provider: 'SadaPay'),
  otherWallet(AccountType.wallet),
  card(AccountType.card),
  gullak(AccountType.gullak);

  const AccountKind(this.type, {this.provider});

  final AccountType type;

  /// Fixed provider for this kind, or null when the person may type one (e.g. "HBL").
  final String? provider;

  /// Bank and card accounts may carry the last 4 digits as a label.
  bool get hasLast4 => this == bank || this == card;

  /// Lets the person type a provider name (bank or wallet name).
  bool get hasFreeProvider => this == bank || this == otherWallet || this == card;

  /// The kind a stored account was created as.
  static AccountKind of(AccountType type, String? provider) => switch (type) {
    AccountType.cash => cash,
    AccountType.bank => bank,
    AccountType.card => card,
    AccountType.gullak => gullak,
    AccountType.other => otherWallet,
    AccountType.wallet => switch (provider?.toLowerCase()) {
      'jazzcash' => jazzcash,
      'easypaisa' => easypaisa,
      'nayapay' => nayapay,
      'sadapay' => sadapay,
      _ => otherWallet,
    },
  };
}
