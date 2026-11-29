import 'package:meta/meta.dart';

import '../../../core/db/tables/ledger_enums.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import 'entry_draft.dart';

/// What a typed line means (FAST-03). Only prefills quick add; the person confirms.
@immutable
class ParsedLine {
  const ParsedLine({
    required this.type,
    this.amount,
    this.categoryKey,
    this.method,
    this.note,
    this.counterparty,
  });

  final EntryType type;
  final Money? amount;

  /// A default category's `system_key` (shared/system_categories.json).
  final String? categoryKey;
  final PayMethod? method;

  /// The words that describe it ("chai with Ali"), without the amount or method.
  final String? note;

  /// Who gave, for gifts such as "eidi Ali 1000".
  final String? counterparty;
}

/// Parses short lines in English, Roman Urdu and common Urdu words: "chai 150",
/// "grocery 4200 jazzcash", "eidi Ali 1000", "petrol 2k card", "بجلی ۳۵۰۰".
///
/// Runs on the device only; the text is never uploaded or logged (CLAUDE.md).
abstract final class OneLineParser {
  static ParsedLine parse(String line, {Currency currency = Currency.pkr}) {
    final words = line.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    Money? amount;
    String? categoryKey;
    PayMethod? method;
    var income = false;
    var gift = false;
    final described = <String>[]; // words kept for the note
    final rest = <String>[]; // words that are neither keyword nor amount nor method

    for (var i = 0; i < words.length; i++) {
      final raw = words[i];
      final w = _clean(raw);
      if (w.isEmpty) continue;
      if (_currencyWords.contains(w)) continue;

      // A minus sign never makes an amount: quick add only records positive amounts.
      if (amount == null && !raw.startsWith('-')) {
        final m = _amount(w, currency);
        if (m != null) {
          amount = m;
          continue;
        }
      }

      // "online card" / "card online" → card (online).
      if ((w == 'card' || w == 'online') && i + 1 < words.length) {
        final next = _clean(words[i + 1]);
        if ({w, next}.containsAll({'card', 'online'})) {
          method = PayMethod.cardOnline;
          i++;
          continue;
        }
      }
      final m = _methods[w];
      if (m != null) {
        method ??= m;
        continue;
      }

      final income0 = _incomeWords[w];
      if (income0 != null) {
        income = true;
        categoryKey ??= income0;
        gift = gift || income0 == 'gift_eidi';
        described.add(raw);
        continue;
      }
      final key = _expenseWords[w];
      if (key != null) {
        categoryKey ??= key;
        described.add(raw);
        continue;
      }
      if (_connectors.contains(w)) {
        described.add(raw);
        continue;
      }
      described.add(raw);
      rest.add(raw);
    }

    final note = described.join(' ').trim();
    final who = rest.join(' ').trim();
    return ParsedLine(
      type: income ? EntryType.income : EntryType.expense,
      amount: amount,
      categoryKey: categoryKey,
      method: method,
      note: note.isEmpty ? null : note,
      counterparty: gift && who.isNotEmpty ? who : null,
    );
  }

  /// Lower-case, without surrounding punctuation; Urdu letters are kept.
  static String _clean(String w) =>
      w.toLowerCase().replaceAll(RegExp(r'^[^\p{L}\p{N}]+|[^\p{L}\p{N}.,]+$', unicode: true), '');

  /// "150", "1,500", "1500.50", "۱۵۰", "2k", "1.5k", "rs150", "rs.150".
  static Money? _amount(String w, Currency currency) {
    var t = w.replaceFirst(RegExp(r'^(rs\.?|pkr)'), '');
    var factor = 1;
    if (t.endsWith('k') && t.length > 1) {
      t = t.substring(0, t.length - 1);
      factor = 1000;
    }
    if (!RegExp(r'[0-9۰-۹٠-٩]').hasMatch(t)) return null;
    final m = Money.tryParse(t, currency);
    if (m == null || !m.isPositive) return null;
    if (factor == 1) return m;
    final scaled = m.minor * factor;
    return scaled > Money.maxMinor ? null : Money.minor(scaled, currency);
  }

  static const _currencyWords = {'rs', 'rs.', 'rupay', 'rupees', 'rupee', 'pkr', 'روپے'};

  /// Small words kept in the note but not used as a name: "chai with Ali", "Ali se eidi".
  static const _connectors = {
    'with',
    'for',
    'from',
    'to',
    'at',
    'and',
    'ka',
    'ki',
    'ke',
    'ko',
    'se',
    'aur',
    'wala',
    'کا',
    'کی',
    'کے',
    'کو',
    'سے',
    'اور',
  };

  static const _methods = <String, PayMethod>{
    'cash': PayMethod.cash,
    'naqd': PayMethod.cash,
    'نقد': PayMethod.cash,
    'card': PayMethod.card,
    'debit': PayMethod.card,
    'credit': PayMethod.card,
    'کارڈ': PayMethod.card,
    'bank': PayMethod.bankTransfer,
    'transfer': PayMethod.bankTransfer,
    'ibft': PayMethod.bankTransfer,
    'raast': PayMethod.raast,
    'jazzcash': PayMethod.jazzcash,
    'jazz': PayMethod.jazzcash,
    'easypaisa': PayMethod.easypaisa,
    'easypaisa.': PayMethod.easypaisa,
    'nayapay': PayMethod.nayapay,
    'sadapay': PayMethod.sadapay,
    'online': PayMethod.otherOnline,
  };

  static const _incomeWords = <String, String>{
    'salary': 'salary',
    'tankhwah': 'salary',
    'tankhah': 'salary',
    'تنخواہ': 'salary',
    'eidi': 'gift_eidi',
    'eidee': 'gift_eidi',
    'عیدی': 'gift_eidi',
    'refund': 'refund',
    'wapsi': 'refund',
    'pocket': 'pocket_money',
    'jebkharch': 'pocket_money',
    'جیب': 'pocket_money',
    'business': 'business',
    'karobar': 'business',
    'income': 'other_income',
    'mila': 'other_income',
    'received': 'other_income',
  };

  static const _expenseWords = <String, String>{
    // Eating out
    'chai': 'eating_out', 'tea': 'eating_out', 'coffee': 'eating_out', 'khana': 'eating_out',
    'lunch': 'eating_out', 'dinner': 'eating_out', 'nashta': 'eating_out',
    'breakfast': 'eating_out', 'burger': 'eating_out', 'pizza': 'eating_out',
    'biryani': 'eating_out', 'restaurant': 'eating_out', 'dhaba': 'eating_out',
    'foodpanda': 'eating_out', 'چائے': 'eating_out', 'کھانا': 'eating_out',
    // Food & groceries
    'grocery': 'food_groceries', 'groceries': 'food_groceries', 'sabzi': 'food_groceries',
    'doodh': 'food_groceries', 'milk': 'food_groceries', 'atta': 'food_groceries',
    'ration': 'food_groceries', 'fruit': 'food_groceries', 'phal': 'food_groceries',
    'bread': 'food_groceries', 'anday': 'food_groceries', 'eggs': 'food_groceries',
    'سبزی': 'food_groceries', 'دودھ': 'food_groceries', 'راشن': 'food_groceries',
    // Transport & fuel
    'rickshaw': 'transport_fuel', 'ricksha': 'transport_fuel', 'taxi': 'transport_fuel',
    'careem': 'transport_fuel', 'uber': 'transport_fuel', 'indrive': 'transport_fuel',
    'bykea': 'transport_fuel', 'bus': 'transport_fuel', 'petrol': 'transport_fuel',
    'fuel': 'transport_fuel', 'diesel': 'transport_fuel', 'cng': 'transport_fuel',
    'parking': 'transport_fuel', 'رکشہ': 'transport_fuel', 'پیٹرول': 'transport_fuel',
    // Utilities
    'bijli': 'utilities', 'electricity': 'utilities', 'gas': 'utilities', 'pani': 'utilities',
    'water': 'utilities', 'internet': 'utilities', 'wifi': 'utilities', 'bill': 'utilities',
    'load': 'utilities', 'recharge': 'utilities', 'بجلی': 'utilities', 'گیس': 'utilities',
    'بل': 'utilities',
    // Rent
    'rent': 'rent', 'kiraya': 'rent', 'کرایہ': 'rent',
    // Education
    'fees': 'education', 'fee': 'education', 'school': 'education', 'tuition': 'education',
    'books': 'education', 'kitab': 'education', 'college': 'education',
    'university': 'education', 'فیس': 'education',
    // Health
    'dawai': 'health', 'medicine': 'health', 'doctor': 'health', 'hospital': 'health',
    'pharmacy': 'health', 'clinic': 'health', 'lab': 'health', 'دوائی': 'health',
    // Home maintenance
    'plumber': 'home_maintenance', 'electrician': 'home_maintenance',
    'repair': 'home_maintenance', 'marammat': 'home_maintenance', 'mistri': 'home_maintenance',
    // Clothing
    'kapray': 'clothing', 'kapre': 'clothing', 'clothes': 'clothing', 'shoes': 'clothing',
    'joote': 'clothing', 'کپڑے': 'clothing',
    // Entertainment
    'movie': 'entertainment', 'cinema': 'entertainment', 'netflix': 'entertainment',
    // Family & gifts
    'gift': 'family_gifts', 'tohfa': 'family_gifts', 'تحفہ': 'family_gifts',
    // Charity
    'sadqa': 'charity', 'sadqah': 'charity', 'sadaqah': 'charity', 'khairat': 'charity',
    'zakat': 'charity', 'charity': 'charity', 'donation': 'charity', 'صدقہ': 'charity',
    'خیرات': 'charity', 'زکوٰۃ': 'charity', 'زکوة': 'charity',
    // Debt repayment
    'qarz': 'debt_repayment', 'installment': 'debt_repayment', 'qist': 'debt_repayment',
  };
}
