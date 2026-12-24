# PortKiller14

macOS 14 port of [PortKiller](https://github.com/productdevbook/port-killer) (MIT, © productdevbook),
forked from upstream commit `2209b0fded4f58b8498aaf855e218a2a2b08067f` (`platforms/macos`).

Upstream requires macOS 15 and Swift 6.2. This fork builds with Xcode 16.2 / Swift 6.0 on macOS 14.

## Changes from upstream
- Target macOS 14, swift-tools 6.0; Swift 6.2 experimental/upcoming settings removed, isolation made explicit.
- KeyboardShortcuts pinned to 2.3.0 (2.4.0 needs tools 6.1).
- Removed: Kubernetes port forwarding, Cloudflare tunnels, Sparkle auto-update, sponsors.

## Build
```
swift build            # debug
swift test
./scripts/build-app.sh # → .build/apple/Products/Release/PortKiller.app
```
