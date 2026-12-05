# PresentationApp Companion module

Bitfocus Companion connection for PresentationApp. It uses `@companion-module/base` 2.2 (Companion 4.3 through 5.1) and the app's `/v1` HTTP API.

## Install

From this directory:

```sh
npm install
npm test
npm run lint
npm run build
```

`npm install` builds the sibling `presentation-control` package, which is the HTTP client.

Point Companion at the module. On macOS, symlink this folder into the developer modules directory and restart Companion:

```sh
mkdir -p "$HOME/Library/Application Support/companion-module-dev"
ln -s "$PWD" "$HOME/Library/Application Support/companion-module-dev/companion-module-presentationapp"
```

Add a **PresentationApp** connection. Host defaults to `127.0.0.1`, port to `8742`. The pairing token is optional. When it is set, every HTTP call sends `Authorization: Bearer <token>`.

## What a connection does

Actions: next, previous, go to slide, go to item, clear words, clear background, clear logo, clear all, apply Look, fire macro, start timer, stop timer, reset timer, toggle logo, set background from the media bin, and route an output.

Feedbacks: layer active (including the logo), item live, timer overrun, and connection state.

Variables: `current_slide`, `next_slide`, `item_title`, and `timer` (every timer, as `Name value`). Each timer also gets `timer_<name>`.

Presets: **15-key Stream Deck page** is five columns by three rows. Place them left to right, top to bottom. **Route output** is the extra key, because a 15-key page cannot hold every action.

## Updates

`/v1/events` is a WebSocket of live state. Timer text is not on that stream, so timers are polled at 4 Hz (`GET /v1/timers`). A saved pairing token also polls `GET /v1/live` at 4 Hz, because the WebSocket client cannot send the `Authorization` header. Without a token, live state comes from the socket, and live state is polled only while the socket is down.

## Routes this module does not invent

Stop is `DELETE /v1/timers/{name}`. That removes the timer. There is no pause that keeps the remaining time.

Reset is `POST /v1/timers` again with the name, mode, and seconds on the button. Posting a timer replaces one with the same name, so the countdown starts over. There is no route that restarts from a duration stored only on the server.

The control server does not check `Authorization` yet. The header is still sent so a later pairing check does not need a module change.

Clear words fires the `clear-lyrics` cue, which clears the slide and the lower third. Logo show, hide, and toggle use `POST /v1/logo`. Backgrounds use `GET /v1/media` and `POST /v1/media/{id}/background`. Those three routes were added with the module. Item-live and logo feedbacks read `itemIndex` and `logo` on `GET /v1/live`.
