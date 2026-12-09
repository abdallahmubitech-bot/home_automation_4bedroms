import '../../domain/entities/scene.dart';

/// JSON persistence model for [Scene].
class SceneModel extends Scene {
  const SceneModel({
    required super.id,
    required super.name,
    required super.description,
    required super.deviceActions,
    super.iconKey,
    super.isBuiltIn,
  });

  factory SceneModel.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> rawActions =
        (json['deviceActions'] as Map?)?.cast<String, dynamic>() ??
            <String, dynamic>{};
    return SceneModel(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String? ?? '',
      deviceActions: rawActions.map(
        (String key, dynamic value) => MapEntry<String, bool>(
          key,
          value == true || value == 1 || value == '1',
        ),
      ),
      iconKey: json['iconKey'] as String? ?? 'auto_awesome',
      isBuiltIn: json['isBuiltIn'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'description': description,
        'deviceActions': deviceActions,
        'iconKey': iconKey,
        'isBuiltIn': isBuiltIn,
      };

  factory SceneModel.fromEntity(Scene scene) {
    if (scene is SceneModel) return scene;
    return SceneModel(
      id: scene.id,
      name: scene.name,
      description: scene.description,
      deviceActions: Map<String, bool>.from(scene.deviceActions),
      iconKey: scene.iconKey,
      isBuiltIn: scene.isBuiltIn,
    );
  }
}
