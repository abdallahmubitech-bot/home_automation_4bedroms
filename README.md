# HomeCore 🏠

**Production-ready smart-home control for a 4-bedroom building** — built with
Flutter 3.x, Material 3, Riverpod and strict **feature-first clean
architecture**, talking straight to ESP32 relay hubs over plain HTTP.

<p align="center">
  <em>Deep midnight dark theme · amber glow for bulbs · cyan glow for sockets ·
  optimistic control with automatic rollback</em>
</p>

---

## Feature overview

| Area | What you get |
| --- | --- |
| **Rooms & devices** | Pre-configured 5-room profile (Parlour, Master Bedroom, Bedroom 2–4) with 14 devices — fully editable: rename, reassign relay channel / ESP32 IP, delete, add |
| **Real-time control** | `GET /relay?ch=N&state=0\|1` with optimistic UI updates, rollback on timeout/failure, periodic `GET /state` reconciliation |
| **Room quick actions** | “All Lights Off” / “All Sockets Off” per room |
| **Master Away Mode** | Whole-building shutdown behind a confirmation dialog |
| **Smart scenes** | Night Mode, Power Outage / Inverter Save Mode, Welcome Home, Movie Time + a full scene builder (pick exactly which devices a scene touches) |
| **Responsive shell** | Mobile: greeting header + room filter pills + 2-column device grid + bottom `NavigationBar`. Tablet/landscape: `NavigationRail` + split view (rooms & quick-scenes sidebar / multi-column grid) |
| **Security & Sensors tab** | Clean modular placeholder ready for ESP32-CAM and temperature/voltage sensor modules |
| **Settings** | Light/dark/system theme, **ESP32 Hub Manager** (connectivity test with latency, bulk IP reassignment), building CRUD, API reference |
| **Persistence** | Rooms/devices/scenes/theme via `shared_preferences` (JSON, versioned keys), first-run seeding |
| **Firmware** | Matching 16-channel ESP32 `.ino` with `/state`, `/relay` and **physical wall-switch fallback** |

## Building layout (default profile)

Single central ESP32 hub at `192.168.4.1` (AP fallback IP — change it in
**Settings › ESP32 Hub Manager**), 16 relay channels across two stacked
8-channel boards:

| ch | room | device | type | watts |
| --- | --- | --- | --- | --- |
| 0 | Parlour | Main Chandelier Bulb | bulb | 60 |
| 1 | Parlour | POP Ambient Lights | bulb | 40 |
| 2 | Parlour | TV & Decoder Socket | socket | 300 |
| 3 | Parlour | AC/Fan Socket | socket | 1500 |
| 4 | Master Bedroom | Ceiling Light | bulb | 36 |
| 5 | Master Bedroom | Bedside Lamp | bulb | 12 |
| 6 | Master Bedroom | Wall Socket | socket | 1000 |
| 7 | Master Bedroom | AC/Water Heater Switch | socket | 2000 |
| 8 | Bedroom 2 | Main Light | bulb | 24 |
| 9 | Bedroom 2 | Study Socket | socket | 500 |
| 10 | Bedroom 3 | Main Light | bulb | 24 |
| 11 | Bedroom 3 | Wall Socket | socket | 1000 |
| 12 | Bedroom 4 | Main Light | bulb | 24 |
| 13 | Bedroom 4 | Wall Socket | socket | 1000 |

Every device models `id · name · roomId · type (bulb|socket) · espNodeIp ·
relayChannel · isOn · isOnline · wattageRating`. Devices may point at **one
central hub or one ESP32 per room** — each device carries its own
`espNodeIp`, so mixed topologies work without code changes.

## Architecture (feature-first clean)

```
lib/
├── main.dart / app.dart
├── core/
│   ├── constants/default_building.dart     # seeded 5-room profile
│   ├── errors/{failures,result}.dart       # sealed Failure + Result<T>
│   ├── network/api_client.dart             # timeout + typed transport errors
│   ├── theme/{app_colors,app_theme}.dart   # design tokens + Material 3 themes
│   ├── utils/{id_generator,time_format}.dart
│   └── widgets/                            # GlowCard, GlowSwitch, ConfirmDialog,
│                                           # EmptyState, SectionHeader, haptics…
└── features/
    ├── smart_control/
    │   ├── domain/
    │   │   ├── entities/          # Device, Room, Scene, BuildingSnapshot
    │   │   ├── repositories/      # DeviceControlRepository (HW), BuildingRepository (storage)
    │   │   └── usecases/          # toggle_device, set_devices_state,
    │   │                          # activate_scene, sync_device_states
    │   ├── data/
    │   │   ├── models/            # JSON models
    │   │   ├── datasources/       # esp32_remote_datasource (HTTP), local_storage
    │   │   └── repositories/      # device_repository_impl, building_repository_impl
    │   └── presentation/
    │       ├── providers/         # building, device control, selection, DI wiring
    │       ├── screens/           # shell, dashboard, device/room editors
│       └── widgets/               # device_tile, room_selector, pills, header…
├── features/scenes/               # Scenes tab + scene builder + quick panel
├── features/cameras/              # domain/data/presentation scaffolding
├── features/sensors/              # domain/data/presentation scaffolding
└── features/settings/             # theme, hub manager, building CRUD, about
```

**Dependency rule:** `presentation → domain ← data`. The UI only knows
`DeviceControlRepository` (interface); `Esp32DeviceRepository`-style HTTP
implementations live in `data/` — swapping in MQTT/WebSocket/cloud later
means adding one class, zero UI changes.

### State flow (optimistic toggle + rollback)

```
tap ─► DeviceControlNotifier.toggleDevice()
        ├─ 1. patch BuildingState instantly (isOn flipped)      ← instant UI
        ├─ 2. ToggleDeviceUseCase → repository → GET /relay     ← network
        ├─ 3. ok  → confirm isOnline=true
        └─ 3. err → roll back isOn + mark node offline           ← rollback

every 20s (and on pull-to-refresh / app start):
      SyncDeviceStatesUseCase → GET /state per hub → reconcile all relays
      (picks up physical wall-switch changes automatically)
```

## Getting started

```bash
flutter pub get
flutter run                 # device/emulator on the same Wi-Fi as the hub
flutter test                # unit + widget tests
flutter analyze
```

Requirements: Flutter 3.x stable, Dart ≥ 3.2.

### Android / iOS cleartext HTTP

The app talks plain HTTP to LAN ESP32s:

* **Android** — `android:usesCleartextTraffic="true"` plus `INTERNET` /
  `ACCESS_NETWORK_STATE` permissions in `android/app/src/main/AndroidManifest.xml`
* **iOS** — `NSAppTransportSecurity → NSAllowsArbitraryLoads +`
  `NSAllowsLocalNetworking` in `ios/Runner/Info.plist`

## ESP32 firmware

`firmware/HomeCoreRelayHub/HomeCoreRelayHub.ino`

1. Install the **esp32** board package (Espressif) in Arduino IDE.
2. Edit `WIFI_SSID` / `WIFI_PASS` (STA mode). If the join fails within 15 s
   the hub starts its own AP: **`HomeCore-Hub` / `homecore123` → 192.168.4.1**
   (the app’s default hub IP, so it works out of the box).
3. Wire relays to the GPIOs in `RELAY_PINS` (16 channels, active-LOW by
   default — flip `RELAY_ACTIVE_LOW` for active-HIGH boards).
4. Optional **wall-switch fallback**: wire a switch between the pin in
   `SWITCH_PINS` and GND (pins 34/35/36/39 are input-only → external 10k
   pull-up required). Every flip toggles that relay locally; the app
   reconciles the true state on its next `/state` sync.
5. Flash, then open `http://<hub-ip>/` for a status page, or test from the
   app: **Settings › ESP32 Hub Manager › Test**.

### HTTP contract

```
GET http://<hub>/relay?ch=<0..63>&state=<0|1>
    → {"ok":true,"ch":3,"state":1}          (400 on bad input)

GET http://<hub>/state
    → {"ch":[0,1,0,...],"uptime":123,"rssi":-61}
```

The app’s parser also accepts `{"0":1,...}`, `{"states":{...}}` and bare
arrays, so firmware payloads can evolve freely.

## Scenes

* **Night Mode** — parlour lights off, bedroom sockets on (chargers).
* **Power Outage / Inverter Save** — every bulb ON (essential lighting),
  every socket OFF to protect the inverter; wattage metadata drives the
  logic.
* **Welcome Home / Movie Time** — soft presets.
* **New Scene** — name it, tick exactly the devices it should touch and
  set their target state; untouched devices keep their current state on
  activation.

## Testing strategy

```
test/
├── app_smoke_test.dart                                  # shell + tabs + optimistic toggle
└── features/smart_control/
    ├── data/model_serialization_test.dart               # JSON round-trips
    ├── domain/usecases/toggle_device_usecase_test.dart  # success/failure mapping
    ├── domain/usecases/activate_scene_usecase_test.dart # partial maps, stale ids, failures
    └── presentation/device_control_provider_test.dart    # optimistic + rollback + sync
```

Hardware is faked at the repository boundary — no network needed.

## Roadmap / extension hooks

* `features/cameras/` — ESP32-CAM MJPEG previews (repository + provider
  already scaffolded).
* `features/sensors/` — temperature / humidity / voltage / current cards.
* `features/settings` — schedules, automations, multi-user.
* Transport swap: implement `DeviceControlRepository` over MQTT (e.g.
  `EspMqttDeviceRepository`) and register it in
  `presentation/providers/di_providers.dart`.

## License

MIT — see repository settings.
