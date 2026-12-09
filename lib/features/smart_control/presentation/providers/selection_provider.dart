import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Currently selected room for the dashboard filter
/// (`null` == All Rooms). Shared between the pills, the sidebar and the
/// grid so selection survives layout switches.
final StateProvider<String?> selectedRoomIdProvider =
    StateProvider<String?>((ref) => null);
