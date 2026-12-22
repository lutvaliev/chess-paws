import 'dart:async';
import 'dart:collection';

import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/waiting_uhu.dart';
import 'package:chess_paws/features/parent_zone/widgets/zone_load_error.dart';
import 'package:chess_paws/features/parent_zone/widgets/zone_row_card.dart';
import 'package:chess_paws/features/parent_zone/widgets/zone_scaffold.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// The packages the app is built with, and a page of license texts for each
/// (docs/ux/parent_zone.md §8). Opened from the data screen in the zone's own
/// navigator, so it stands behind the parental gate. Holds no links.
class LicensesScreen extends StatefulWidget {
  const LicensesScreen({super.key});

  @override
  State<LicensesScreen> createState() => _LicensesScreenState();
}

/// Licenses by package, in alphabetical order.
typedef _Packages = List<MapEntry<String, List<LicenseEntry>>>;

class _LicensesScreenState extends State<LicensesScreen> {
  late Future<_Packages> _packages = _load();

  static Future<_Packages> _load() async {
    try {
      // If Flutter cannot read its license file, the stream never ends.
      return await _read().timeout(const Duration(seconds: 20));
    } on Object catch (e) {
      debugPrint('Licenses: not loaded: ${e.runtimeType}');
      rethrow;
    }
  }

  static Future<_Packages> _read() async {
    final byName = SplayTreeMap<String, List<LicenseEntry>>((a, b) {
      final order = a.toLowerCase().compareTo(b.toLowerCase());
      return order != 0 ? order : a.compareTo(b);
    });
    await for (final entry in LicenseRegistry.licenses) {
      for (final package in entry.packages.toSet()) {
        (byName[package] ??= []).add(entry);
      }
    }
    return byName.entries.toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final title = l10n.dataLicenses;
    return FutureBuilder(
      future: _packages,
      builder: (context, snapshot) {
        final packages = snapshot.data;
        if (snapshot.connectionState != ConnectionState.done) {
          return ZoneScaffold(
            title: title,
            child: const Padding(
              padding: EdgeInsets.only(top: 80),
              child: WaitingUhu(emptyAtFirst: true),
            ),
          );
        }
        if (packages == null) {
          return ZoneScaffold(
            title: title,
            child: ZoneLoadError(
              onRetry: () => setState(() {
                _packages = _load();
              }),
            ),
          );
        }
        return ZoneScaffold.list(
          title: title,
          itemCount: packages.length,
          itemBuilder: (context, i) {
            final MapEntry(key: name, value: licenses) = packages[i];
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ZoneRowCard(
                key: ValueKey('license-$name'),
                title: _breakable(name),
                label: name,
                detail: l10n.dataLicenseCount(licenses.length),
                onTap: () => unawaited(
                  Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) =>
                          _PackageScreen(name: name, licenses: licenses),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

/// Lets a long package name go on in the next line after `_` and `-`.
String _breakable(String name) =>
    name.replaceAllMapped(RegExp('[_-]'), (m) => '${m[0]}\u200B');

class _PackageScreen extends StatelessWidget {
  const _PackageScreen({required this.name, required this.licenses});

  final String name;
  final List<LicenseEntry> licenses;

  @override
  Widget build(BuildContext context) => ZoneScaffold.list(
    title: AppLocalizations.of(context).dataLicenses,
    itemCount: licenses.length + 1,
    itemBuilder: (context, i) => i == 0
        ? Semantics(
            header: true,
            child: Text(
              _breakable(name),
              key: const ValueKey('license-package'),
              semanticsLabel: name,
              style: zoneTitle.copyWith(fontSize: 20),
            ),
          )
        : _LicenseText(licenses[i - 1], first: i == 1),
  );
}

class _LicenseText extends StatelessWidget {
  const _LicenseText(this.license, {required this.first});

  final LicenseEntry license;
  final bool first;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (!first)
        const Padding(
          padding: EdgeInsets.only(top: 20),
          child: Divider(
            height: 1.5,
            thickness: 1.5,
            color: ForestPalette.cardEdge,
          ),
        ),
      for (final paragraph in license.paragraphs)
        Padding(
          padding: EdgeInsetsDirectional.only(
            top: 10,
            start: paragraph.indent > 0
                // Deep indents would leave no room on a small phone.
                ? 12.0 * paragraph.indent.clamp(0, 4)
                : 0,
          ),
          // Screen readers go through it paragraph by paragraph.
          child: Semantics(
            container: true,
            child: Text(
              paragraph.text,
              textAlign: paragraph.indent == LicenseParagraph.centeredIndent
                  ? TextAlign.center
                  : null,
              style: zoneSmallText,
            ),
          ),
        ),
    ],
  );
}
