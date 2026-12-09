/// A future ESP32-CAM stream endpoint.
///
/// Placeholder entity — the cameras module ships as architectural
/// scaffolding so a live stream plugs straight into the existing shell.
class Camera {
  const Camera({
    required this.id,
    required this.name,
    required this.streamUrl,
    required this.roomId,
    this.isOnline = false,
    this.username,
    this.password,
  });

  final String id;
  final String name;

  /// MJPEG / ESP32-CAM snapshot URL, e.g.
  /// `http://192.168.4.2:81/stream`.
  final String streamUrl;

  final String roomId;
  final bool isOnline;
  final String? username;
  final String? password;

  Camera copyWith({
    String? name,
    String? streamUrl,
    String? roomId,
    bool? isOnline,
  }) {
    return Camera(
      id: id,
      name: name ?? this.name,
      streamUrl: streamUrl ?? this.streamUrl,
      roomId: roomId ?? this.roomId,
      isOnline: isOnline ?? this.isOnline,
      username: username,
      password: password,
    );
  }
}
