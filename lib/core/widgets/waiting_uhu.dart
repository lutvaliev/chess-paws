import 'dart:async';

import 'package:chess_paws/core/widgets/forest/uhu_view.dart';
import 'package:flutter/widgets.dart';

/// Content is loading: Uhu is there at once and "thinks" if it takes longer
/// than 300 ms. No spinner.
class WaitingUhu extends StatefulWidget {
  const WaitingUhu({this.emptyAtFirst = false, super.key});

  /// Nothing at all during the first 300 ms.
  final bool emptyAtFirst;

  @override
  State<WaitingUhu> createState() => _WaitingUhuState();
}

class _WaitingUhuState extends State<WaitingUhu> {
  var _thinking = false;
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _thinking = true);
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.emptyAtFirst && !_thinking
      ? const SizedBox(height: 96)
      : Center(child: UhuView(size: 96, thinking: _thinking));
}
