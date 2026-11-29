import 'package:meta/meta.dart';

import '../tables/ledger_enums.dart';

/// Search and filters for the entries list (TXN-09). Empty sets and nulls mean "any".
/// All conditions are combined with AND; values inside one set are OR.
@immutable
class TransactionQuery {
  const TransactionQuery({
    this.from,
    this.to,
    this.types = const {},
    this.accountIds = const {},
    this.categoryIds = const {},
    this.uncategorized = false,
    this.methods = const {},
    this.minAmount,
    this.maxAmount,
    this.text = '',
    this.textCategoryIds = const {},
    this.tag,
  });

  /// Inclusive `YYYY-MM-DD` bounds on `occurred_on`.
  final String? from;
  final String? to;
  final Set<TxnType> types;

  /// Matches either leg, so a transfer shows under both accounts.
  final Set<String> accountIds;

  /// With [uncategorized], entries without a category also match.
  final Set<String> categoryIds;
  final bool uncategorized;
  final Set<PayMethod> methods;

  /// Inclusive bounds in minor units on the size of the amount (adjustments are signed).
  final int? minAmount;
  final int? maxAmount;

  /// Free text: matches note, who/where, own payment method name, or a tag (case-insensitive, anywhere in the text),
  /// or a category in [textCategoryIds] (categories whose shown name matches; the names are
  /// translated in the app, not stored, so the caller resolves them).
  final String text;
  final Set<String> textCategoryIds;

  /// Exact (normalised) tag.
  final String? tag;

  bool get isEmpty =>
      from == null &&
      to == null &&
      types.isEmpty &&
      accountIds.isEmpty &&
      categoryIds.isEmpty &&
      !uncategorized &&
      methods.isEmpty &&
      minAmount == null &&
      maxAmount == null &&
      text.trim().isEmpty &&
      tag == null;

  /// How many filter groups are set (for the "Filters (3)" badge); text is not counted.
  int get activeFilters => [
    from != null || to != null,
    types.isNotEmpty,
    accountIds.isNotEmpty,
    categoryIds.isNotEmpty || uncategorized,
    methods.isNotEmpty,
    minAmount != null || maxAmount != null,
    tag != null,
  ].where((x) => x).length;

  static const _unset = Object();

  TransactionQuery copyWith({
    Object? from = _unset,
    Object? to = _unset,
    Set<TxnType>? types,
    Set<String>? accountIds,
    Set<String>? categoryIds,
    bool? uncategorized,
    Set<PayMethod>? methods,
    Object? minAmount = _unset,
    Object? maxAmount = _unset,
    String? text,
    Set<String>? textCategoryIds,
    Object? tag = _unset,
  }) => TransactionQuery(
    from: identical(from, _unset) ? this.from : from as String?,
    to: identical(to, _unset) ? this.to : to as String?,
    types: types ?? this.types,
    accountIds: accountIds ?? this.accountIds,
    categoryIds: categoryIds ?? this.categoryIds,
    uncategorized: uncategorized ?? this.uncategorized,
    methods: methods ?? this.methods,
    minAmount: identical(minAmount, _unset) ? this.minAmount : minAmount as int?,
    maxAmount: identical(maxAmount, _unset) ? this.maxAmount : maxAmount as int?,
    text: text ?? this.text,
    textCategoryIds: textCategoryIds ?? this.textCategoryIds,
    tag: identical(tag, _unset) ? this.tag : tag as String?,
  );

  /// Same filters, no search text (what "Clear filters" keeps is the text).
  TransactionQuery get onlyText => TransactionQuery(text: text, textCategoryIds: textCategoryIds);

  @override
  bool operator ==(Object other) =>
      other is TransactionQuery &&
      other.from == from &&
      other.to == to &&
      _setEq(other.types, types) &&
      _setEq(other.accountIds, accountIds) &&
      _setEq(other.categoryIds, categoryIds) &&
      other.uncategorized == uncategorized &&
      _setEq(other.methods, methods) &&
      other.minAmount == minAmount &&
      other.maxAmount == maxAmount &&
      other.text == text &&
      _setEq(other.textCategoryIds, textCategoryIds) &&
      other.tag == tag;

  @override
  int get hashCode => Object.hash(
    from,
    to,
    Object.hashAllUnordered(types),
    Object.hashAllUnordered(accountIds),
    Object.hashAllUnordered(categoryIds),
    uncategorized,
    Object.hashAllUnordered(methods),
    minAmount,
    maxAmount,
    text,
    Object.hashAllUnordered(textCategoryIds),
    tag,
  );

  static bool _setEq<T>(Set<T> a, Set<T> b) => a.length == b.length && a.containsAll(b);
}
