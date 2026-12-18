import 'dart:async';

import 'package:chess_paws/core/board/painters/animal_piece_painter.dart';
import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/settings/forest_animal.dart';
import 'package:chess_paws/core/voice/voice_providers.dart';
import 'package:chess_paws/core/widgets/forest/chapter_emblem.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/forest/uhu_view.dart';
import 'package:chess_paws/core/widgets/uhu_voice_builder.dart';
import 'package:chess_paws/data/progress/profile_repository.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// `/bedtime`: the daily limit is used up (PROJECT_BRIEF §3.6, D-027). Uhu
/// puts the animals to sleep. No timer, no "come back in …", nothing to
/// tap except Uhu (repeat) and the grown-ups' door.
class BedtimeScreen extends ConsumerStatefulWidget {
  const BedtimeScreen({super.key});

  static const voiceKey = 'uhu.bedtime.goodnight';

  /// Dusk colors of the sky behind the sleeping forest.
  static const duskTop = Color(0xFFDCD6F0);
  static const duskBottom = Color(0xFFF3EBCB);

  @override
  ConsumerState<BedtimeScreen> createState() => _BedtimeScreenState();
}

class _BedtimeScreenState extends ConsumerState<BedtimeScreen> {
  late final VoiceService _voice = ref.read(voiceServiceProvider);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_voice.say(const [BedtimeScreen.voiceKey]));
    });
  }

  @override
  void dispose() {
    _voice.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings =
        ref.watch(storedSettingsProvider).value ?? StoredSettings.defaults;
    final name = ref.watch(childProfileProvider).value?.name;
    final mode = settings.ageMode;
    final tap = mode.minTapTarget;
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [BedtimeScreen.duskTop, BedtimeScreen.duskBottom],
            ),
          ),
          child: SafeArea(
            // Scrolls only when large text does not fit a small phone.
            child: LayoutBuilder(
              builder: (context, box) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: box.maxHeight),
                  child: IntrinsicHeight(
                    child: Column(
                      children: [
                        Align(
                          alignment: Alignment.topRight,
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: IconButton.filledTonal(
                              key: const ValueKey('bedtime-grown-ups'),
                              style: IconButton.styleFrom(
                                minimumSize: Size.square(tap),
                                fixedSize: Size.square(tap),
                              ),
                              iconSize: tap * 0.55,
                              tooltip: l10n.grownUpsTitle,
                              onPressed: () {
                                _voice.stop();
                                context.go(AppRoutes.grownUps);
                              },
                              icon: const Icon(Icons.escalator_warning_rounded),
                            ),
                          ),
                        ),
                        const Spacer(),
                        UhuVoiceBuilder(
                          builder:
                              (context, {required speaking, required line}) =>
                                  UhuView(
                                    key: const ValueKey('bedtime-uhu'),
                                    size: 150,
                                    speaking: speaking,
                                    dozing: !speaking,
                                    label: l10n.repeatButtonLabel,
                                    onTap: () => unawaited(_voice.repeatLast()),
                                  ),
                        ),
                        const SizedBox(height: 24),
                        _SleepingAnimals(first: settings.animal),
                        const SizedBox(height: 24),
                        if (mode == AgeMode.junior)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 32),
                            child: Text(
                              name == null
                                  ? l10n.bedtimeText
                                  : l10n.bedtimeTextNamed(name),
                              key: const ValueKey('bedtime-text'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: ForestPalette.ink,
                              ),
                            ),
                          ),
                        const Spacer(flex: 2),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Three animals asleep, the child's own in the middle.
class _SleepingAnimals extends StatelessWidget {
  const _SleepingAnimals({required this.first});

  final ForestAnimal? first;

  @override
  Widget build(BuildContext context) {
    final middle = first ?? ForestAnimal.values.first;
    final others = ForestAnimal.values.where((a) => a != middle).take(2);
    final animals = [others.first, middle, others.last];
    return ExcludeSemantics(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (final animal in animals)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: SizedBox(
                width: animal == middle ? 88 : 68,
                height: animal == middle ? 112 : 92,
                child: Stack(
                  children: [
                    Positioned.fill(
                      top: 24,
                      child: AnimalPiece(
                        piece: animal.piece,
                        size: animal == middle ? 88 : 68,
                      ),
                    ),
                    const Positioned(
                      right: 0,
                      top: 0,
                      width: 28,
                      height: 28,
                      child: CustomPaint(painter: ZzzPainter()),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
