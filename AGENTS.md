# Presentation App (ProPresenter replacement)

Native macOS presentation app for live services. Composites on the GPU and sends outputs over NDI. First deployment is Sound Church; nothing is hardcoded to it. Clean-room: never copy GPL code (FreeShow etc. are behavior references only).

## Stack
- Swift Package Manager, Apple Silicon, macOS 14+. NDI SDK for Apple at `/Library/NDI SDK for Apple` (override with `PRESENTATION_NDI_LIBRARY`).
- Also contains `companion-module/` and `streamdeck-plugin/`.

## Build / run / test
- Build: `swift build`  (release .app: `Scripts/build-app.sh`)
- Run: `PRESENTATION_HOME="$PWD" PRESENTATION_PORT=8742 swift run PresentationApp`
- Test: `swift test`
- README.md has the full architecture and milestone notes; read it before larger changes.

## Rules
- Never put passwords, VPN keys, or NAS logins in code or commits.
- Ask before `git push` or deleting files. Keep changes small and run the tests after each change.
