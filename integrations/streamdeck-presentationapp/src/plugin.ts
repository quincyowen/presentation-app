import streamDeck, {
	action,
	SingletonAction,
	type KeyDownEvent,
	type WillAppearEvent,
	type WillDisappearEvent,
	type DidReceiveSettingsEvent,
} from '@elgato/streamdeck'
import {
	ControlClient,
	ShowSession,
	actionRequest,
	isLivePayload,
	normalizeEndpoint,
	readOptions,
	type ActionId,
} from 'presentation-control'
import type { TitleRole } from './keys.js'
import { forget, paint, remember } from './titles.js'

type KeySettings = {
	[key: string]: string | number | boolean | null
}

const client = new ControlClient(normalizeEndpoint({}))
const session = new ShowSession(client)
session.subscribe((snapshot) => paint(snapshot))

function settingsOf(value: KeySettings | undefined): Record<string, unknown> {
	return value ?? {}
}

async function press(actionId: string, ev: KeyDownEvent<KeySettings>): Promise<void> {
	if (!actionId) return
	try {
		const request = actionRequest(actionId as ActionId, readOptions(settingsOf(ev.payload.settings)))
		const result = await client.send(request)
		if (result.status >= 400) {
			const message = result.json && typeof result.json === 'object' && 'error' in result.json ? String(result.json.error) : `HTTP ${result.status}`
			streamDeck.logger.error(message)
			await ev.action.showAlert()
			return
		}
		if (isLivePayload(result.json)) session.adoptLive(result.json)
		await ev.action.showOk()
	} catch (error) {
		streamDeck.logger.error(error instanceof Error ? error.message : 'Request failed')
		await ev.action.showAlert()
	}
}

function makeKey(actionId: string, role: TitleRole) {
	return class extends SingletonAction<KeySettings> {
		override async onKeyDown(ev: KeyDownEvent<KeySettings>): Promise<void> {
			await press(actionId, ev)
		}

		override onWillAppear(ev: WillAppearEvent<KeySettings>): void {
			rememberKey(ev.action, role, settingsOf(ev.payload.settings))
		}

		override onDidReceiveSettings(ev: DidReceiveSettingsEvent<KeySettings>): void {
			rememberKey(ev.action, role, settingsOf(ev.payload.settings))
		}

		override onWillDisappear(ev: WillDisappearEvent<KeySettings>): void {
			forget(ev.action.id)
		}
	}
}

@action({ UUID: 'com.quincyowen.presentationapp.next' })
class NextKey extends makeKey('next', 'slide') {}
@action({ UUID: 'com.quincyowen.presentationapp.previous' })
class PreviousKey extends makeKey('previous', 'none') {}
@action({ UUID: 'com.quincyowen.presentationapp.go-slide' })
class GoSlideKey extends makeKey('go_slide', 'none') {}
@action({ UUID: 'com.quincyowen.presentationapp.go-item' })
class GoItemKey extends makeKey('go_item', 'none') {}
@action({ UUID: 'com.quincyowen.presentationapp.clear-words' })
class ClearWordsKey extends makeKey('clear_words', 'none') {}
@action({ UUID: 'com.quincyowen.presentationapp.clear-background' })
class ClearBackgroundKey extends makeKey('clear_background', 'none') {}
@action({ UUID: 'com.quincyowen.presentationapp.clear-logo' })
class ClearLogoKey extends makeKey('clear_logo', 'none') {}
@action({ UUID: 'com.quincyowen.presentationapp.clear-all' })
class ClearAllKey extends makeKey('clear_all', 'none') {}
@action({ UUID: 'com.quincyowen.presentationapp.look' })
class LookKey extends makeKey('apply_look', 'none') {}
@action({ UUID: 'com.quincyowen.presentationapp.macro' })
class MacroKey extends makeKey('fire_macro', 'none') {}
@action({ UUID: 'com.quincyowen.presentationapp.timer-start' })
class TimerStartKey extends makeKey('timer_start', 'timer') {}
@action({ UUID: 'com.quincyowen.presentationapp.timer-stop' })
class TimerStopKey extends makeKey('timer_stop', 'timer') {}
@action({ UUID: 'com.quincyowen.presentationapp.timer-reset' })
class TimerResetKey extends makeKey('timer_reset', 'timer') {}
@action({ UUID: 'com.quincyowen.presentationapp.logo' })
class LogoKey extends makeKey('toggle_logo', 'none') {}
@action({ UUID: 'com.quincyowen.presentationapp.background' })
class BackgroundKey extends makeKey('set_background', 'none') {}
@action({ UUID: 'com.quincyowen.presentationapp.route' })
class RouteKey extends makeKey('route_output', 'none') {}
@action({ UUID: 'com.quincyowen.presentationapp.slide-title' })
class SlideTitleKey extends makeKey('', 'slide') {}
@action({ UUID: 'com.quincyowen.presentationapp.timer-title' })
class TimerTitleKey extends makeKey('', 'timer') {}

for (const Key of [
	NextKey,
	PreviousKey,
	GoSlideKey,
	GoItemKey,
	ClearWordsKey,
	ClearBackgroundKey,
	ClearLogoKey,
	ClearAllKey,
	LookKey,
	MacroKey,
	TimerStartKey,
	TimerStopKey,
	TimerResetKey,
	LogoKey,
	BackgroundKey,
	RouteKey,
	SlideTitleKey,
	TimerTitleKey,
]) {
	streamDeck.actions.registerAction(new Key())
}

streamDeck.settings.onDidReceiveGlobalSettings((event) => {
	applyConnection(event.settings)
})

void streamDeck.connect().then(async () => {
	applyConnection(await streamDeck.settings.getGlobalSettings())
	session.start()
})

function rememberKey(key: { id: string }, role: TitleRole, settings: Record<string, unknown>): void {
	const titled = key as { id: string; setTitle?: (title: string) => Promise<void> }
	if (typeof titled.setTitle !== 'function') return
	const setTitle = titled.setTitle.bind(titled)
	remember(key.id, (title) => setTitle(title ?? ''), role, settings)
}

function applyConnection(settings: { host?: unknown; port?: unknown; token?: unknown }): void {
	try {
		const next = normalizeEndpoint({
			host: settings.host,
			port: settings.port,
			token: settings.token,
		})
		client.setEndpoint(next)
	} catch (error) {
		streamDeck.logger.error(error instanceof Error ? error.message : 'Bad connection settings')
	}
}
