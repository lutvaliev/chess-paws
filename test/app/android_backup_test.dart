// D-027: the database may hold the nickname, so it is only ever backed up
// encrypted. Android 8.1 and older cannot promise that.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  String read(String path) =>
      File('android/app/src/main/$path').readAsStringSync();

  test('no backup below Android 9, only encrypted ones from there on', () {
    expect(
      read('AndroidManifest.xml'),
      contains('android:allowBackup="@bool/allow_backup"'),
    );
    expect(read('res/values/bools.xml'), contains('>false<'));
    expect(read('res/values-v28/bools.xml'), contains('>true<'));
    final includes = RegExp(
      '<include[^>]*>',
    ).allMatches(read('res/xml/backup_rules.xml')).map((m) => m[0]);
    // Encrypted, or directly from phone to phone; never anything else.
    expect(includes, hasLength(2));
    expect(
      includes,
      everyElement(
        startsWith('<include domain="file" path="chess_paws.sqlite" '),
      ),
    );
    expect(includes.first, contains('requireFlags="clientSideEncryption"'));
    expect(includes.last, contains('requireFlags="deviceToDeviceTransfer"'));
    expect(
      read('res/xml/data_extraction_rules.xml'),
      contains('disableIfNoEncryptionCapabilities="true"'),
    );
  });
}
