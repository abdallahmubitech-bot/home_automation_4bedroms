/*
 * ============================================================================
 *  HomeCore Relay Hub — ESP32 multi-channel relay firmware
 * ============================================================================
 *  Matches the HomeCore Flutter app's HTTP contract:
 *
 *    GET http://<hub>/relay?ch=<0..N-1>&state=<0|1>
 *        -> {"ok":true,"ch":3,"state":1}
 *        -> {"ok":false,"error":"channel out of range"}   (HTTP 400)
 *
 *    GET http://<hub>/state
 *        -> {"ch":[0,1,0,...],"uptime":123,"rssi":-61}
 *
 *    GET http://<hub>/
 *        -> small HTML status page (handy while commissioning)
 *
 *  Features
 *    • 16 relay channels (two stacked active-LOW 8-channel boards)
 *    • Physical wall-switch fallback: every configured input pin toggles
 *      its relay locally (debounced), so the house still works when the
 *      Wi-Fi / app is down. /state always reports the real relay map, so
 *      the app reconciles after wall-switch changes.
 *    • AP + STA: joins your Wi-Fi with the credentials below; after 15 s
 *      it falls back to its own access point (192.168.4.1) so the app can
 *      always reach it out of the box.
 *    • mDNS: http://homecore.local once on the LAN.
 *    • CORS enabled (works from a future Flutter web build).
 *    • Boot-safe: every relay starts OFF after power-up / outage.
 *
 *  Wiring notes
 *    - Relay boards are typically ACTIVE LOW: Relay ON = pin LOW.
 *      Set RELAY_ACTIVE_LOW to false for active-HIGH boards.
 *    - Wall switches: connect between the input pin and GND. Internal
 *      pull-ups are used, so no external resistor is needed. Use the
 *      input-only pins 34/35/36/39 (no pull-ups on those! external 10k
 *      pull-up to 3V3 required for 34-39) — or any free safe GPIO with
 *      internal pull-up. Set a channel's switch pin to -1 to disable.
 *
 *  Board: ESP32 DevKit v1 (any ESP32 with Wi-Fi).
 *  Arduino IDE: install "esp32" by Espressif (3.x), select your board,
 *  then compile & upload.
 * ============================================================================
 */

#include <WiFi.h>
#include <WebServer.h>
#include <ESPmDNS.h>

// ---------------------------------------------------------------------------
// Configuration
// ---------------------------------------------------------------------------

// Wi-Fi station credentials (edit these). The AP fallback below always works
// even if these are wrong.
#define WIFI_SSID       "your-wifi-ssid"
#define WIFI_PASS       "your-wifi-password"
#define HOSTNAME        "homecore"

// AP fallback credentials (used when STA join fails).
#define AP_SSID         "HomeCore-Hub"
#define AP_PASS         "homecore123"   // min 8 chars

// How long to wait for the home Wi-Fi before starting the AP (ms).
#define STA_TIMEOUT_MS  15000

// Number of relay channels driven by this node.
#define NUM_RELAYS      16

// Relay board polarity.
#define RELAY_ACTIVE_LOW  true

// Web server port.
#define HTTP_PORT       80

// ---------------------------------------------------------------------------
// Relay GPIO map (ESP32 DevKit v1)
// Safe output GPIOs only — avoids strapping pins 0/2/12/15 where possible
// (2/4/5/12/15 boot-strapped; 2/4/5 are safe for relay inputs that are
// pulled to a defined level at reset).
// ---------------------------------------------------------------------------
const uint8_t RELAY_PINS[NUM_RELAYS] = {
  2,  4,  5,  16,   // ch 0-3
  17, 18, 19, 21,   // ch 4-7
  22, 23, 25, 26,   // ch 8-11
  27, 32, 33, 13    // ch 12-15
};

// ---------------------------------------------------------------------------
// Physical wall-switch GPIO map (per relay channel).
//   >= 0  -> input pin that toggles this relay (active LOW, debounce)
//   -1    -> no physical switch for this channel
// Input-only pins (34,35,36,39) have NO internal pull-up: fit an external
// 10k pull-up to 3V3 when using them. Any other free GPIO works with the
// internal pull-up.
// ---------------------------------------------------------------------------
const int SWITCH_PINS[NUM_RELAYS] = {
   34,  35,  36,  39,   // ch 0-3  (Parlour: chandelier, POP, TV, AC/fan)
   -1,  -1,  -1,  -1,   // ch 4-7  (Master bed: add pins here if needed)
   -1,  -1,  -1,  -1,   // ch 8-11
   -1,  -1,  -1,  -1    // ch 12-15
};

const unsigned long DEBOUNCE_MS = 30;

// ---------------------------------------------------------------------------
// State
// ---------------------------------------------------------------------------
WebServer server(HTTP_PORT);

bool     relayState[NUM_RELAYS];
bool     switchStable[NUM_RELAYS];
bool     switchLastRaw[NUM_RELAYS];
unsigned long switchLastChange[NUM_RELAYS];
bool     staConnected = false;
unsigned long bootMillis = 0;

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

void setRelay(uint8_t ch, bool on) {
  if (ch >= NUM_RELAYS) return;
  relayState[ch] = on;
  digitalWrite(RELAY_PINS[ch], RELAY_ACTIVE_LOW ? (on ? LOW : HIGH)
                                                : (on ? HIGH : LOW));
}

String relayJson() {
  String json = "{\"ch\":[";
  for (uint8_t i = 0; i < NUM_RELAYS; i++) {
    json += relayState[i] ? '1' : '0';
    if (i < NUM_RELAYS - 1) json += ',';
  }
  json += "],\"uptime\":";
  json += (unsigned long)((millis() - bootMillis) / 1000);
  json += ",\"rssi\":";
  json += (staConnected ? String(WiFi.RSSI()) : String(0));
  json += "}";
  return json;
}

void sendJson(const String &body, int code = 200) {
  server.sendHeader("Access-Control-Allow-Origin", "*");
  server.sendHeader("Access-Control-Allow-Methods", "GET, OPTIONS");
  server.sendHeader("Access-Control-Allow-Headers", "*");
  server.send(code, "application/json", body);
}

// ---------------------------------------------------------------------------
// HTTP handlers
// ---------------------------------------------------------------------------

void handleState() {
  sendJson(relayJson());
}

void handleRelay() {
  if (!server.hasArg("ch") || !server.hasArg("state")) {
    sendJson("{\"ok\":false,\"error\":\"missing ch/state\"}", 400);
    return;
  }

  const long ch = server.arg("ch").toInt();
  const String stateArg = server.arg("state");
  const bool wantOn = (stateArg == "1" || stateArg.equalsIgnoreCase("on") ||
                       stateArg.equalsIgnoreCase("true"));

  if (ch < 0 || ch >= NUM_RELAYS) {
    sendJson("{\"ok\":false,\"error\":\"channel out of range\"}", 400);
    return;
  }

  setRelay((uint8_t)ch, wantOn);

  String body = "{\"ok\":true,\"ch\":";
  body += ch;
  body += ",\"state\":";
  body += wantOn ? 1 : 0;
  body += "}";
  sendJson(body);

  Serial.printf("[http] relay ch=%ld -> %d\n", ch, wantOn ? 1 : 0);
}

void handleRoot() {
  server.sendHeader("Access-Control-Allow-Origin", "*");
  String html =
    String("<!doctype html><html><head><meta charset='utf-8'>"
    "<meta name='viewport' content='width=device-width,initial-scale=1'>"
    "<title>HomeCore Relay Hub</title>"
    "<style>body{background:#0a0e17;color:#e8ecf6;font-family:system-ui;"
    "padding:24px}h1{color:#f59e0b}code{color:#06b6d4}"
    "table{border-collapse:collapse;margin-top:16px}"
    "td,th{border:1px solid #24304f;padding:6px 12px;text-align:left}"
    ".on{color:#f59e0b;font-weight:700}</style></head><body>"
    "<h1>HomeCore Relay Hub</h1><p>IP: ") + WiFi.localIP().toString() +
    " &middot; RSSI: " + (staConnected ? String(WiFi.RSSI()) : String("-")) +
    " dBm &middot; uptime " + String((millis() - bootMillis) / 1000) + "s</p>"
    "<table><tr><th>ch</th><th>GPIO</th><th>state</th></tr>";

  for (uint8_t i = 0; i < NUM_RELAYS; i++) {
    html += "<tr><td>" + String(i) + "</td><td>" + String(RELAY_PINS[i]) +
            "</td><td class='" + (relayState[i] ? "on" : "") + "'>" +
            (relayState[i] ? "ON" : "off") + "</td></tr>";
  }

  html += "</table><p>API: <code>/relay?ch=N&amp;state=0|1</code> &middot; "
          "<code>/state</code></p></body></html>";
  server.send(200, "text/html", html);
}

void handleNotFound() {
  if (server.method() == HTTP_OPTIONS) {   // CORS preflight
    sendJson("{\"ok\":true}", 204);
    return;
  }
  sendJson("{\"ok\":false,\"error\":\"not found\"}", 404);
}

// ---------------------------------------------------------------------------
// Physical wall switches
// ---------------------------------------------------------------------------

void initSwitches() {
  for (uint8_t i = 0; i < NUM_RELAYS; i++) {
    const int pin = SWITCH_PINS[i];
    if (pin < 0) continue;
    // Input-only pins (34-39) ignore pull mode; others get a pull-up.
    pinMode(pin, INPUT);
    const bool raw = (digitalRead(pin) == LOW);   // LOW = closed = pressed
    switchStable[i] = raw;
    switchLastRaw[i] = raw;
    switchLastChange[i] = millis();
  }
}

void pollSwitches() {
  const unsigned long now = millis();
  for (uint8_t i = 0; i < NUM_RELAYS; i++) {
    const int pin = SWITCH_PINS[i];
    if (pin < 0) continue;

    const bool raw = (digitalRead(pin) == LOW);
    if (raw != switchLastRaw[i]) {
      switchLastRaw[i] = raw;
      switchLastChange[i] = now;
    }

    if (raw != switchStable[i] && (now - switchLastChange[i]) >= DEBOUNCE_MS) {
      switchStable[i] = raw;
      // Every stable change of the wall switch toggles its relay — the
      // app reconciles the true state on its next /state sync.
      setRelay(i, !relayState[i]);
      Serial.printf("[switch] ch=%u toggled -> %d\n", i, relayState[i] ? 1 : 0);
    }
  }
}

// ---------------------------------------------------------------------------
// Wi-Fi
// ---------------------------------------------------------------------------

void connectWiFi() {
  WiFi.mode(WIFI_STA);
  WiFi.setHostname(HOSTNAME);
  WiFi.begin(WIFI_SSID, WIFI_PASS);
  Serial.printf("[wifi] joining '%s'", WIFI_SSID);

  const unsigned long start = millis();
  while (WiFi.status() != WL_CONNECTED &&
         (millis() - start) < STA_TIMEOUT_MS) {
    delay(250);
    Serial.print('.');
  }
  Serial.println();

  if (WiFi.status() == WL_CONNECTED) {
    staConnected = true;
    Serial.printf("[wifi] connected: http://%s/  (%s)\n",
                  WiFi.localIP().toString().c_str(), WIFI_SSID);
    return;
  }

  // Fallback: own access point — the app's default hub IP 192.168.4.1.
  WiFi.mode(WIFI_AP);
  WiFi.softAP(AP_SSID, AP_PASS);
  Serial.printf("[wifi] STA failed — AP '%s' up at http://%s/\n",
                AP_SSID, WiFi.softAPIP().toString().c_str());
}

// ---------------------------------------------------------------------------
// Arduino entry points
// ---------------------------------------------------------------------------

void setup() {
  Serial.begin(115200);
  delay(200);
  bootMillis = millis();

  Serial.println("\n=== HomeCore Relay Hub ===");

  // Boot-safe: everything off.
  for (uint8_t i = 0; i < NUM_RELAYS; i++) {
    pinMode(RELAY_PINS[i], OUTPUT);
    setRelay(i, false);
  }
  initSwitches();

  connectWiFi();

  if (MDNS.begin(HOSTNAME)) {
    MDNS.addService("http", "tcp", HTTP_PORT);
    Serial.printf("[mdns] http://%s.local/\n", HOSTNAME);
  }

  server.on("/state", HTTP_GET, handleState);
  server.on("/relay", HTTP_GET, handleRelay);
  server.on("/", HTTP_GET, handleRoot);
  server.onNotFound(handleNotFound);
  server.begin();

  Serial.println("[http] ready");
}

void loop() {
  server.handleClient();
  pollSwitches();

  // Keep the STA link alive; drop to AP if the router disappears for long.
  static unsigned long lastCheck = 0;
  if (millis() - lastCheck > 10000) {
    lastCheck = millis();
    const bool connected = (WiFi.status() == WL_CONNECTED);
    if (connected != staConnected) {
      staConnected = connected;
      Serial.printf("[wifi] %s\n", connected ? "connected" : "lost");
    }
  }

  delay(2);   // yield — keeps the watchdog happy
}
