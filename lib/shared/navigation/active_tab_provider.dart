import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Index reserved for the Map tab in [RootShell]'s `_screens` list —
/// referenced by [MapScreen] to check whether it's the currently visible tab.
const int kMapTabIndex = 0;

/// Index reserved for the Transit tab in [RootShell]'s `_screens` list —
/// referenced when deep-linking in from the bus schedule Home Screen widget.
const int kTransitTabIndex = 1;

class ActiveTabNotifier extends Notifier<int> {
  @override
  int build() => kMapTabIndex;

  void setActiveTab(int index) => state = index;
}

final activeTabProvider = NotifierProvider<ActiveTabNotifier, int>(
  ActiveTabNotifier.new,
);
