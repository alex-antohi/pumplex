// The link and version seam (burger ticket 02, D596): the app can open a web
// page or an email address and read its version. Android is faked.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/files.dart';
import 'package:gym_app/links.dart';

import 'support.dart';

void main() {
  testWidgets('the policy page and the contact address open', (t) async {
    final files = Files(t);
    expect(await openLink(privacyPolicyUrl), isTrue);
    expect(await openLink(contactMailto), isTrue);
    expect(files.links, [privacyPolicyUrl, contactMailto]);
    expect(privacyPolicyUrl, startsWith('https://'));
    expect(contactMailto, startsWith('mailto:'));
    // The app and the privacy policy give the same contact address.
    expect(File('docs/privacy.html').readAsStringSync(), contains('href="$contactMailto"'));
  });

  testWidgets('no app for the link: false', (t) async {
    final files = Files(t)..canOpenLinks = false;
    expect(await openLink(privacyPolicyUrl), isFalse);
    expect(files.links, [privacyPolicyUrl]);
  });

  testWidgets('the version name comes from the build', (t) async {
    Files(t).version = '1.2.3';
    expect(await appVersion(), '1.2.3');
  });
}
