# MiniJuegos

App iOS SwiftUI con 4 minijuegos 1v1 competitivos con multijugador por
Bluetooth / Wi-Fi local (MultipeerConnectivity).

## Juegos

1. **Sudoku** 9x9 — generador determinista con seed y solver.
2. **Sopa de Letras** 10x10 — selección por drag en H/V/diagonales.
3. **Velocidad Mental** — 40 operaciones básicas en 60 segundos.
4. **Crucigrama** — pack curado de 5x5.

Los 4 juegos usan un PRNG determinista (splitmix64) sembrado con una
`UInt64`, de modo que ambos peers ven exactamente el mismo puzzle con
sólo compartir la semilla.

## Multijugador

- `MultipeerConnectivity` (Bluetooth + Wi-Fi peer-to-peer, sin router).
- Códigos de sala de 4 caracteres alfanuméricos (sin O/0/I/1 para
  evitar ambigüedad).
- Service type `mjg-room`, declarado en `Info.plist` como
  `NSBonjourServices` (requerido por iOS 14+).
- El código de sala viaja en `discoveryInfo["code"]` y el browser filtra
  por coincidencia antes de invitar.

## Reinicio mutuo

Cualquiera de los dos peers puede pedir reinicio. El match sólo se
reinicia cuando ambos lo aceptan; entonces el peer con `UUID` más bajo
genera una nueva `seed` y la manda, para evitar que ambos generen
semillas distintas a la vez.

## Requisitos

- Xcode 15+
- iOS 17+
- [XcodeGen](https://github.com/yonaskolb/XcodeGen)

## Cómo abrirlo

```sh
brew install xcodegen     # si no lo tenés
cd MiniJuegos
xcodegen generate
open MiniJuegos.xcodeproj
```

> El `.xcodeproj` **no** está versionado a propósito: se regenera desde
> `project.yml` con XcodeGen. Cualquier cambio estructural (archivos,
> frameworks, permisos, etc.) va en `project.yml`.

## Estructura

```
MiniJuegos/
├── project.yml
└── MiniJuegos/
    ├── MiniJuegosApp.swift
    ├── Info.plist
    ├── Assets.xcassets/
    ├── Models/              — seed, tipos, room code
    ├── Multiplayer/         — MultipeerSession, coordinator, protocolo
    ├── Views/               — Home, Lobby, GamePicker, GameContainer
    └── Games/
        ├── Sudoku/
        ├── WordSearch/
        ├── SpeedMath/
        └── Crossword/
```

## Protocolo entre peers

Mensajes `Codable` (ver `Multiplayer/PeerMessage.swift`):

- `hello` — saludo inicial con nombre y UUID.
- `chooseGame(GameType)` — el host propone un juego.
- `startGame(seed, GameType)` — arranca la partida con esa semilla.
- `gameEvent(Data)` — eventos opacos internos del juego.
- `scoreUpdate(Int)` — actualiza el marcador propio.
- `finishGame(winnerUUID)` — terminó la partida.
- `requestRestart` / `cancelRestart` / `agreeRestart` — handshake
  para reiniciar.
- `leave` — salida voluntaria.
