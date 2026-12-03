import 'package:flutter_test/flutter_test.dart';
import 'package:meralocal_app/core/strings.dart';

void main() {
  test('Hindi and English have the same keys', () {
    // tr() returns the key itself when nothing is found, so a missing key shows up here.
    for (final key in ['app_name', 'accept_job', 'send_request', 'pick_workers', 'logout']) {
      expect(tr('en', key), isNot(key));
      expect(tr('hi', key), isNot(key));
    }
  });

  test('local languages fall back to Hindi, Urdu and Punjabi to English', () {
    expect(tr('braj', 'logout'), tr('hi', 'logout'));
    expect(tr('hr', 'logout'), tr('hi', 'logout'));
    expect(tr('ur', 'logout'), tr('en', 'logout'));
    expect(tr('pa', 'logout'), tr('en', 'logout'));
  });

  test('Urdu is the only right-to-left language', () {
    expect(kLanguages.where((l) => l.rtl).map((l) => l.code), ['ur']);
  });
}
