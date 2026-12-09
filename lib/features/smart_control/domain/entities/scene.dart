/// A smart scene: an explicit `deviceId -> desiredState` action map.
///
/// Scenes are *partial* — devices missing from [deviceActions] are left
/// untouched when the scene activates, which lets "Night Mode" switch off
/// the parlour lights without disturbing anything else.
class Scene {
  const Scene({
    required this.id,
    required this.name,
    required this.description,
    required this.deviceActions,
    this.iconKey = 'auto_awesome',
    this.isBuiltIn = false,
  });

  final String id;
  final String name;
  final String description;
  final Map<String, bool> deviceActions;
  final String iconKey;

  /// Built-in scenes ship with the default building profile.
  final bool isBuiltIn;

  int get actionCount => deviceActions.length;

  /// Number of actions that would apply to [existingDeviceIds].
  int applicableCount(Iterable<String> existingDeviceIds) {
    final Set<String> ids = existingDeviceIds.toSet();
    return deviceActions.keys.where(ids.contains).length;
  }

  Scene copyWith({
    String? name,
    String? description,
    Map<String, bool>? deviceActions,
    String? iconKey,
  }) {
    return Scene(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      deviceActions: deviceActions ?? this.deviceActions,
      iconKey: iconKey ?? this.iconKey,
      isBuiltIn: isBuiltIn,
    );
  }

  @override
  String toString() => 'Scene($name, ${deviceActions.length} actions)';
}
