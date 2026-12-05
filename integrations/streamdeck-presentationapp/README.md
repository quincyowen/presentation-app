# PresentationApp Stream Deck plugin

Stream Deck plugin for PresentationApp, built with the Stream Deck SDK 2 (`@elgato/streamdeck` 2.1, manifest `SDKVersion` 2) in Node and TypeScript. It calls the same `/v1` routes as the Companion module.

## Install

From this directory, with Node 20 or newer:

```sh
npm install
npm test
npm run lint
npm run build
```

The build writes `com.quincyowen.presentationapp.sdPlugin/bin/plugin.js`. Copy the whole `.sdPlugin` folder into Stream Deck's plugins folder and restart Stream Deck.

macOS:

```sh
mkdir -p "$HOME/Library/Application Support/com.elgato.StreamDeck/Plugins"
rm -rf "$HOME/Library/Application Support/com.elgato.StreamDeck/Plugins/com.quincyowen.presentationapp.sdPlugin"
cp -R com.quincyowen.presentationapp.sdPlugin "$HOME/Library/Application Support/com.elgato.StreamDeck/Plugins/"
```

The plugin needs Stream Deck 6.4 or newer. Drag any PresentationApp action onto a key. The property inspector sets the host, port, and optional pairing token for the whole plugin. Those are global settings. Host defaults to `127.0.0.1` and port to `8742`.

## Keys

Next, previous, go to slide, go to item, clear words, clear background, clear logo, clear all, apply Look, fire macro, start timer, stop timer, reset timer, toggle logo, set background, and route output.

**Current slide** shows the live slide text and does not send a command. **Next** shows that same text and advances. **Start timer**, **Stop timer**, **Reset timer**, and **Timer** show the timer value (`Name` and the reading).

## Updates

Same polling rule as the Companion module. Timer readings are polled at 4 Hz because `/v1/events` only pushes live state. A pairing token is sent on HTTP calls and, when set, live state is polled too, because the socket cannot carry `Authorization`.

Stop deletes the timer. Reset posts the timer again from the seconds on the key. The server does not enforce the pairing token yet. Logo and media-bin backgrounds use `POST /v1/logo`, `GET /v1/media`, and `POST /v1/media/{id}/background`.
