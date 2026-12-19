import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether the child's screen time counts where the app is now. It counts
/// everywhere except under a [ScreenTimeExempt].
class ScreenTimePlaces extends ChangeNotifier {
  var _exempt = 0;

  bool get counts => _exempt == 0;

  void _add(int change) {
    final before = counts;
    _exempt += change;
    if (counts != before) notifyListeners();
  }
}

final screenTimePlacesProvider = Provider<ScreenTimePlaces>(
  (ref) => ScreenTimePlaces(),
);

/// Time does not count while this is mounted: the parent zone, the first
/// launch, the bedtime screen.
class ScreenTimeExempt extends ConsumerStatefulWidget {
  const ScreenTimeExempt({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<ScreenTimeExempt> createState() => _ScreenTimeExemptState();
}

class _ScreenTimeExemptState extends ConsumerState<ScreenTimeExempt> {
  late final ScreenTimePlaces _places;

  @override
  void initState() {
    super.initState();
    _places = ref.read(screenTimePlacesProvider).._add(1);
  }

  @override
  void dispose() {
    _places._add(-1);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
