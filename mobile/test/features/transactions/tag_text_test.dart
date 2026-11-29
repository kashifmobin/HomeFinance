import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/core/db/tables/ledger_enums.dart';
import 'package:home_ledger/core/money/currency.dart';
import 'package:home_ledger/features/transactions/domain/entry_draft.dart';
import 'package:home_ledger/features/transactions/domain/tag_text.dart';

void main() {
  test('normalise: trim, lower-case, no leading #, single spaces', () {
    expect(TagText.normalise('  #Eid  Gifts '), 'eid gifts');
    expect(TagText.normalise('##school'), 'school');
    expect(TagText.normalise('عید'), 'عید');
    expect(TagText.normalise(' # '), isNull);
  });

  test('parse splits on Latin and Urdu commas', () {
    expect(TagText.parse('eid, School ,'), ['eid', 'school']);
    expect(TagText.parse('عید، اسکول'), ['عید', 'اسکول']);
  });

  test('clean removes duplicates and keeps order', () {
    expect(TagText.clean(['Eid', 'school', '#eid']), ['eid', 'school']);
  });

  EntryDraft draft({List<String> tags = const [], String counterparty = ''}) => EntryDraft(
    type: EntryType.expense,
    amountText: '100',
    currency: Currency.pkr,
    accountId: 'cash',
    method: PayMethod.cash,
    purpose: PurposeType.spend,
    occurredOn: DateTime(2026, 11, 29),
    tags: tags,
    counterparty: counterparty,
  );

  test('entry limits: 10 tags of up to 30 characters; who/where up to 100', () {
    expect(draft(tags: [for (var i = 0; i < 11; i++) 't$i']).errors(), {
      'tags': EntryFieldError.tooManyTags,
    });
    expect(draft(tags: ['x' * 31]).errors(), {'tags': EntryFieldError.tagTooLong});
    expect(draft(counterparty: 'x' * 101).errors(), {
      'counterparty': EntryFieldError.counterpartyTooLong,
    });
    final input = draft(tags: ['Eid', 'eid', 'Family'], counterparty: ' Imtiaz ').validate()!;
    expect(input.tags, ['eid', 'family']);
    expect(input.counterparty, 'Imtiaz');
  });
}
