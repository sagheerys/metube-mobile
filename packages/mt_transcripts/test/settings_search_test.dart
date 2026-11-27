import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:test/test.dart';

const _key = SettingEntry(
  id: 'ai.key',
  title: 'المفتاح',
  path: ['الذكاء الاصطناعي', 'المزوّد'],
  words: ['API', 'رمز', 'توكن'],
);
const _cloudflare = SettingEntry(
  id: 'server.cloudflare',
  title: 'Cloudflare Access',
  path: ['السيرفر', 'إعداد السيرفر'],
  words: ['مفتاح الوصول', 'رمز', 'نفق'],
);
const _notices = SettingEntry(
  id: 'ai.notices',
  title: 'إشعارات المعالجة',
  path: ['الذكاء الاصطناعي', 'المزوّد'],
  words: ['تنبيه'],
);
const _arrivals = SettingEntry(
  id: 'subs.notify',
  title: 'نبّهني بما يصل تلقائياً',
  path: ['السيرفر', 'الاشتراكات'],
  words: ['إشعار', 'تنبيه'],
);
const _all = [_key, _cloudflare, _notices, _arrivals];

void main() {
  test('**the guard**: a setting is found by its name first, then by '
      'another word, which is told', () {
    final hits = searchSettings(_all, 'مفتاح');
    expect(hits.map((h) => h.entry.id), ['ai.key', 'server.cloudflare']);
    expect(hits.first.via, isNull);
    expect(hits.last.via, 'مفتاح الوصول');
  });

  test('spelling is folded: no hamza, no marks, any case', () {
    expect(searchSettings(_all, 'اشعار').map((h) => h.entry.id), [
      'ai.notices',
      'subs.notify',
    ]);
    expect(
      searchSettings(_all, 'cloudFLARE').single.entry.id,
      'server.cloudflare',
    );
    expect(searchSettings(_all, 'نبهني').single.entry.id, 'subs.notify');
  });

  test('every word of the query must be there', () {
    expect(
      searchSettings(_all, 'مفتاح نفق').single.entry.id,
      'server.cloudflare',
    );
    expect(searchSettings(_all, 'بلوتوث'), isEmpty);
    expect(searchSettings(_all, '   '), isEmpty);
  });

  test('the page a setting is on finds it too, after the names', () {
    final hits = searchSettings(_all, 'المزود');
    expect(hits.map((h) => h.entry.id), ['ai.key', 'ai.notices']);
    expect(hits.every((h) => h.via == null), isTrue);
  });

  test('a hidden setting keeps its place and opens on what reveals it', () {
    final hidden = _notices.hiddenBy(
      'Shows once a provider is added',
      reveal: 'ai.add',
    );
    final hit = searchSettings([hidden], 'اشعار').single;
    expect(hit.entry.hidden, 'Shows once a provider is added');
    expect(hit.entry.openId, 'ai.add');
    expect(_notices.openId, 'ai.notices');
  });

  test('the language files keep the other words in one line', () {
    expect(settingWords('عنوان، رابط ،IP،'), ['عنوان', 'رابط', 'IP']);
    expect(settingWords('address, link , '), ['address', 'link']);
  });
}
