import 'dart:async';

import 'package:chess_paws/core/audio/sfx_service.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/settings/feedback_settings.dart';
import 'package:chess_paws/core/voice/voice_providers.dart';
import 'package:chess_paws/data/db/app_database.dart';
import 'package:chess_paws/data/db/database_provider.dart';
import 'package:chess_paws/data/progress/feedback_store.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase db;
  late ProviderContainer container;
  late SettingsRepository settings;

  setUp(() {
    db = AppDatabase.inMemory();
    settings = SettingsRepository(db);
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        sfxServiceProvider.overrideWithValue(FakeSfx()),
        ...feedbackStoreOverrides,
      ],
    );
    addTearDown(() async {
      container.dispose();
      await db.close();
    });
  });

  // Nothing listens to the switches here, as on most screens: only the
  // voice service exists.
  Future<void> settle() => pumpEventQueue(times: 50);

  test('sounds: stored, read again, and back when saving fails', () async {
    container.read(voiceServiceProvider);
    await settle();
    expect(container.read(soundsEnabledProvider), isTrue);
    final sounds = container.read(soundsEnabledProvider.notifier);
    final saved = sounds.set(enabled: false);
    expect(container.read(soundsEnabledProvider), isFalse, reason: 'at once');
    expect(await saved, isTrue);
    await settle();
    expect(container.read(soundsEnabledProvider), isFalse);
    expect((await settings.load(kDefaultProfileId)).sounds, isFalse);

    await settings.setSounds(kDefaultProfileId, enabled: true);
    await settle();
    expect(container.read(soundsEnabledProvider), isTrue);

    await db.eraseAllData(); // Refuses every write from now on.
    expect(await sounds.set(enabled: false), isFalse);
    expect(container.read(soundsEnabledProvider), isTrue);
  });

  test('voice off: the line stops and later ones are shown, not heard; '
      'never in the 3-5 mode', () async {
    final voice = container.read(voiceServiceProvider);
    await settle();
    VoiceOutcome? outcome;
    unawaited(voice.say(['uhu.a']).then((o) => outcome = o));
    expect(voice.isSpeaking, isTrue);
    await container.read(voiceEnabledProvider.notifier).set(enabled: false);
    await settle();
    expect(container.read(voiceMutedProvider), isTrue);
    expect(voice.isSpeaking, isFalse);
    expect(outcome, VoiceOutcome.interrupted);

    await settings.setAgeMode(kDefaultProfileId, AgeMode.toddler);
    await settle();
    expect(container.read(voiceMutedProvider), isFalse);
    expect(container.read(voiceEnabledProvider), isFalse, reason: 'kept');
    await settings.setAgeMode(kDefaultProfileId, AgeMode.junior);
    await settle();
    expect(container.read(voiceMutedProvider), isTrue);
  });
}
