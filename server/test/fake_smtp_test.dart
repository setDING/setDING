import 'package:setding_server/fake_smtp.dart';
import 'package:test/test.dart';

void main() {
  // Regression test for #2209: the random token of a link may contain "--", and
  // the soft line break may fall right before it.
  test('a line that starts with -- is no boundary unless declared', () {
    const link = 'http://127.0.0.1:8090/reset-password/abc.def.ghi--jkl';
    final mail = Mail(
      ['a@setding.test'],
      [
        'Subject: Reset',
        'Content-Type: multipart/mixed;',
        ' boundary="outer+1"',
        '',
        '--outer+1',
        'Content-Type: multipart/alternative; boundary=inner',
        '',
        '--inner',
        'Content-Type: text/plain; charset=UTF-8',
        'Content-Transfer-Encoding: quoted-printable',
        '',
        'Reset ( http://127.0.0.1:8090/reset-password/abc.def.ghi=',
        '--jkl )',
        '--inner',
        'Content-Type: text/html; charset=UTF-8',
        'Content-Transfer-Encoding: quoted-printable',
        '',
        '<a href=3D"http://127.0.0.1:8090/reset-password/abc.def.ghi--jkl">=',
        'Reset</a>',
        '--inner--',
        '--outer+1--',
        '',
      ].join('\r\n'),
    );
    expect(mail.links, [link]);
    expect(mail.text, contains('Reset ( $link )'));
    expect(mail.text, contains('">Reset</a>'));
    expect(mail.text, isNot(contains('inner')));
  });
}
