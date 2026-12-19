import 'dart:async';

import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/setup_choices.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/features/parent_zone/widgets/zone_scaffold.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Lets in what a nickname may contain (docs/ux/parent_zone.md §5.2). While
/// an input method composes a letter, the check waits.
class NicknameFormatter extends TextInputFormatter {
  NicknameFormatter({required this.onChecked});

  /// Called after every check: was anything left out?
  final ValueChanged<bool> onChecked;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.composing.isValid && !newValue.composing.isCollapsed) {
      return newValue;
    }
    final text = filterNicknameInput(newValue.text);
    if (text == newValue.text) {
      if (text != oldValue.text) onChecked(false);
      return newValue;
    }
    onChecked(true);
    // A full field takes nothing more, also not in its middle, where the
    // last letter would fall out.
    final isFull = oldValue.text.characters.length >= maxNicknameLength;
    if (isFull &&
        oldValue.selection.isCollapsed &&
        !oldValue.composing.isValid &&
        newValue.text.length > oldValue.text.length) {
      return oldValue;
    }
    final end = newValue.selection.end.clamp(0, newValue.text.length);
    final before = filterNicknameInput(newValue.text.substring(0, end));
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(
        offset: before.length.clamp(0, text.length),
      ),
    );
  }
}

/// The child's nickname. Saved on Done, when the field loses focus, when the
/// screen is left and when the app is hidden. It is never logged, also not
/// when saving fails.
class NicknameField extends ConsumerStatefulWidget {
  const NicknameField({
    required this.initial,
    required this.mode,
    required this.onSaved,
    super.key,
  });

  final String? initial;
  final AgeMode mode;

  /// Called with `false` if saving failed.
  final ValueChanged<bool> onSaved;

  @override
  ConsumerState<NicknameField> createState() => _NicknameFieldState();
}

class _NicknameFieldState extends ConsumerState<NicknameField> {
  late final SettingsRepository _repository;
  late final AppLifecycleListener _lifecycle;
  late final TextEditingController _text;
  final _focus = FocusNode();
  late String? _saved = widget.initial;
  var _leftOut = false;

  @override
  void initState() {
    super.initState();
    _repository = ref.read(settingsRepositoryProvider);
    _text = TextEditingController(text: widget.initial)
      ..addListener(() => setState(() {}));
    _focus.addListener(() {
      if (!_focus.hasFocus) unawaited(_save(finished: true));
      if (mounted) setState(() {});
    });
    _lifecycle = AppLifecycleListener(onHide: () => unawaited(_save()));
  }

  @override
  void dispose() {
    unawaited(_save());
    _lifecycle.dispose();
    _focus.dispose();
    _text.dispose();
    super.dispose();
  }

  /// With [finished] the field then shows what is stored, also when nothing
  /// had to be saved.
  Future<void> _save({bool finished = false}) async {
    final nickname = normalizeNickname(_text.text);
    if (nickname == _saved) {
      if (finished) _showSaved();
      return;
    }
    final before = _saved;
    _saved = nickname;
    var saved = true;
    try {
      await _repository.setNickname(kDefaultProfileId, nickname);
    } on Object catch (e) {
      debugPrint('Parent zone: nickname not saved: ${e.runtimeType}');
      saved = false;
      _saved = before;
    }
    if (!mounted) return;
    if (!saved || finished || !_focus.hasFocus) _showSaved();
    widget.onSaved(saved);
  }

  void _showSaved() {
    final text = _saved ?? '';
    if (_text.text != text) _text.text = text;
  }

  /// Cut, copy, paste and select all. The other actions would hand the
  /// nickname to a search engine or another app.
  static Widget _menu(BuildContext context, EditableTextState field) {
    if (SystemContextMenu.isSupportedByField(field)) {
      return SystemContextMenu.editableText(
        editableTextState: field,
        items: [
          for (final item in SystemContextMenu.getDefaultItems(field))
            if (item is IOSSystemContextMenuItemCut ||
                item is IOSSystemContextMenuItemCopy ||
                item is IOSSystemContextMenuItemPaste ||
                item is IOSSystemContextMenuItemSelectAll)
              item,
        ],
      );
    }
    const allowed = {
      ContextMenuButtonType.cut,
      ContextMenuButtonType.copy,
      ContextMenuButtonType.paste,
      ContextMenuButtonType.selectAll,
    };
    return AdaptiveTextSelectionToolbar.buttonItems(
      anchors: field.contextMenuAnchors,
      buttonItems: [
        for (final item in field.contextMenuButtonItems)
          if (allowed.contains(item.type)) item,
      ],
    );
  }

  void _clear() {
    _text.clear();
    unawaited(_save());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = zoneTitle.copyWith(
      fontSize: 20,
      fontWeight: FontWeight.w700,
    );
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: color, width: width),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(child: ChoiceHeading(l10n.profileNickname)),
        Semantics(
          label: l10n.profileNickname,
          child: TextField(
            key: const ValueKey('nickname'),
            controller: _text,
            focusNode: _focus,
            style: style,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            autocorrect: false,
            enableSuggestions: false,
            enableIMEPersonalizedLearning: false,
            autofillHints: null,
            inputFormatters: [
              NicknameFormatter(
                onChecked: (leftOut) => setState(() => _leftOut = leftOut),
              ),
            ],
            contextMenuBuilder: _menu,
            onSubmitted: (_) => unawaited(_save(finished: true)),
            onTapOutside: (_) => _focus.unfocus(),
            decoration: InputDecoration(
              filled: true,
              fillColor: ForestPalette.bubble,
              constraints: const BoxConstraints(minHeight: 56),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 14,
              ),
              // A hint of two lines would keep its room under a short name.
              hintText: _text.text.isEmpty ? l10n.profileNicknameNone : null,
              hintMaxLines: 2,
              hintStyle: style.copyWith(color: ForestPalette.inkSoft),
              enabledBorder: border(ForestPalette.inkSoft, 2),
              focusedBorder: border(ForestPalette.playGreen, 3),
              suffixIcon: _text.text.isEmpty
                  ? null
                  : IconButton(
                      key: const ValueKey('nickname-clear'),
                      tooltip: l10n.profileNicknameClear,
                      color: ForestPalette.inkSoft,
                      onPressed: _clear,
                      icon: const Icon(Icons.close_rounded),
                    ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Semantics(
          liveRegion: _leftOut,
          child: Text(
            l10n.profileNicknameHelp,
            key: const ValueKey('nickname-help'),
            style: _leftOut
                ? zoneSmallText.copyWith(color: ForestPalette.ink)
                : zoneSmallText,
          ),
        ),
        if (widget.mode == AgeMode.toddler) ...[
          const SizedBox(height: 6),
          Text(l10n.profileNicknameToddler, style: zoneSmallText),
        ],
      ],
    );
  }
}
