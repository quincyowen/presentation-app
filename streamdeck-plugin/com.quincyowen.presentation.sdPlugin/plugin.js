#!/usr/bin/env node
// Stream Deck plugin. Stream Deck launches this file with -port, -pluginUUID and
// -registerEvent. Keys call the Presentation HTTP API; the Slide key shows the live slide.

const { parseArgs } = require('./args.js')
const { pathFor } = require('./routes.js')
const { apiBase } = require('./api.js')
const { postInit } = require('./request-init.js')
const { registerMessage, setTitleMessage, parseMessage } = require('./messages.js')
const { showAlertMessage, showOkMessage } = require('./alerts.js')
const { reconnectDelay } = require('./backoff.js')
const { goKeyRequest } = require('./go-key.js')
const { slideTitle } = require('./title.js')
const { clearLayerKeyRequest } = require('./clear-layer-key.js')
const { stageMessageKeyRequest } = require('./stage-message-key.js')
const { lookKeyRequest } = require('./look-key.js')
const { cueKeyRequest } = require('./cue-key.js')
const { timerTitle } = require('./timer-title.js')
const { stateMessage } = require('./key-state.js')
const { jumpKeyRequest } = require('./jump-key.js')
const { propKeyRequest } = require('./prop-key.js')
const { layerTextKeyRequest } = require('./text-key.js')
const { timerKeyRequest } = require('./timer-key.js')
const { workspaceKeyRequest } = require('./workspace-key.js')
const { toggleOn } = require('./toggle-on.js')
const { transportTitle } = require('./transport-title.js')
const { itemKeyRequest } = require('./item-key.js')
const { colorKeyRequest } = require('./color-key.js')
const { scriptureKeyRequest } = require('./scripture-key.js')
const { autoAdvanceKeyRequest } = require('./auto-advance-key.js')
const { inputKeyRequest } = require('./input-key.js')
const { maskKeyRequest } = require('./mask-key.js')
const { counterTitle } = require('./counter-title.js')
const { transitionKeyRequest } = require('./transition-key.js')
const { messageKeyRequest } = require('./message-key.js')
const { audioKeyRequest } = require('./audio-key.js')
const { audioDeviceKeyRequest } = require('./audio-device-key.js')
const { sundayLockKeyRequest } = require('./sunday-lock-key.js')
const { liveTitle } = require('./live-title.js')
const { timerClearKeyRequest } = require('./timer-clear-key.js')
const { itemStepKeyRequest } = require('./item-step-key.js')
const { audioTitle } = require('./audio-title.js')
const { inputTitle } = require('./input-title.js')
const { sectionKeyRequest } = require('./section-key.js')
const { cameraKeyRequest } = require('./camera-key.js')
const { ndiTitle } = require('./ndi-title.js')
const { cpuTitle } = require('./cpu-title.js')
const { previewTitle } = require('./preview-title.js')
const { checklistTitle } = require('./checklist-title.js')

const STATUS_ACTION = 'com.quincyowen.presentation.status'
const TIMER_ACTION = 'com.quincyowen.presentation.timerdisplay'
const TRANSPORT_ACTION = 'com.quincyowen.presentation.transport'
const COUNTER_ACTION = 'com.quincyowen.presentation.counter'
const LIVE_ACTION = 'com.quincyowen.presentation.livetitle'
const STATUS_TITLES = {
	'com.quincyowen.presentation.audiotitle': ['/v1/status', audioTitle],
	'com.quincyowen.presentation.inputtitle': ['/v1/status', inputTitle],
	'com.quincyowen.presentation.ndititle': ['/v1/status', ndiTitle],
	'com.quincyowen.presentation.cputitle': ['/v1/status', cpuTitle],
	'com.quincyowen.presentation.previewtitle': ['/v1/live', previewTitle],
	'com.quincyowen.presentation.checklisttitle': ['/v1/checklist', checklistTitle],
}
const TOGGLE_PATHS = {
	'com.quincyowen.presentation.loop': '/v1/transport/loop',
	'com.quincyowen.presentation.vamp': '/v1/transport/vamp',
	'com.quincyowen.presentation.immediate': '/v1/transport/immediate',
}
const KEY_REQUESTS = [goKeyRequest, clearLayerKeyRequest, stageMessageKeyRequest, lookKeyRequest, cueKeyRequest, jumpKeyRequest, propKeyRequest, layerTextKeyRequest, timerKeyRequest, workspaceKeyRequest, itemKeyRequest, colorKeyRequest, scriptureKeyRequest, autoAdvanceKeyRequest, inputKeyRequest, maskKeyRequest, transitionKeyRequest, messageKeyRequest, audioKeyRequest, audioDeviceKeyRequest, sundayLockKeyRequest, timerClearKeyRequest, itemStepKeyRequest, sectionKeyRequest, cameraKeyRequest]
const args = parseArgs(process.argv.slice(2))
const port = args.port
const uuid = args.pluginUUID
const registerEvent = args.registerEvent || 'registerPlugin'
const api = apiBase(process.env.PRESENTATION_API)

const statusContexts = new Set()
const timerContexts = new Map()
const toggleContexts = new Map()
const transportContexts = new Set()
const counterContexts = new Set()
const liveContexts = new Set()
const statusTitleContexts = new Map()
let transport = {}
let socket = null
let failures = 0
let pollTimer = null

function send(text) {
	if (socket && socket.readyState === 1) socket.send(text)
}

async function call(path, body, method) {
	const init = method === 'DELETE' ? { method: 'DELETE' } : postInit(body)
	const response = await fetch(`${api}${path}`, init)
	if (!response.ok) throw new Error(`HTTP ${response.status}`)
}

async function getJSON(path) {
	try {
		const response = await fetch(`${api}${path}`)
		return response.ok ? await response.json() : null
	} catch {
		return null
	}
}

async function pollStatus() {
	if (statusContexts.size > 0 || counterContexts.size > 0 || liveContexts.size > 0) {
		const live = await getJSON('/v1/live')
		const title = live ? slideTitle(live) : 'Offline'
		for (const context of statusContexts) send(setTitleMessage(context, title))
		for (const context of counterContexts) send(setTitleMessage(context, counterTitle(live)))
		for (const context of liveContexts) send(setTitleMessage(context, liveTitle(live)))
	}
	if (timerContexts.size > 0) {
		const timers = await getJSON('/v1/timers')
		for (const [context, name] of timerContexts) send(setTitleMessage(context, timerTitle(timers, name)))
	}
	if (statusTitleContexts.size > 0) {
		const fetched = new Map()
		for (const [context, action] of statusTitleContexts) {
			const [path, title] = STATUS_TITLES[action]
			if (!fetched.has(path)) fetched.set(path, await getJSON(path))
			send(setTitleMessage(context, title(fetched.get(path))))
		}
	}
	if (toggleContexts.size > 0 || transportContexts.size > 0) {
		const json = await getJSON('/v1/transport')
		transport = json ?? {}
		for (const context of transportContexts) send(setTitleMessage(context, transportTitle(json)))
		for (const [context, action] of toggleContexts) {
			const message = stateMessage(context, toggleOn(transport, action))
			if (message) send(message)
		}
	}
}

function handle(message) {
	if (message.event === 'willAppear' || message.event === 'didReceiveSettings') {
		if (message.action === STATUS_ACTION) statusContexts.add(message.context)
		if (message.action === TRANSPORT_ACTION) transportContexts.add(message.context)
		if (message.action === COUNTER_ACTION) counterContexts.add(message.context)
		if (message.action === LIVE_ACTION) liveContexts.add(message.context)
		if (Object.hasOwn(STATUS_TITLES, message.action)) statusTitleContexts.set(message.context, message.action)
		if (message.action === TIMER_ACTION) timerContexts.set(message.context, message.payload?.settings?.name ?? 'Sermon')
		if (Object.hasOwn(TOGGLE_PATHS, message.action)) toggleContexts.set(message.context, message.action)
		pollStatus()
		return
	}
	if (message.event === 'willDisappear') {
		statusContexts.delete(message.context)
		timerContexts.delete(message.context)
		transportContexts.delete(message.context)
		counterContexts.delete(message.context)
		liveContexts.delete(message.context)
		statusTitleContexts.delete(message.context)
		toggleContexts.delete(message.context)
		return
	}
	if (message.event !== 'keyDown') return
	let request = null
	for (const build of KEY_REQUESTS) request = request || build(message)
	if (!request && Object.hasOwn(TOGGLE_PATHS, message.action)) {
		request = { path: TOGGLE_PATHS[message.action], body: { enabled: !toggleOn(transport, message.action) } }
	}
	if (!request && pathFor(message.action)) request = { path: pathFor(message.action), body: {} }
	if (!request) return
	call(request.path, request.body, request.method)
		.then(() => {
			send(showOkMessage(message.context))
			pollStatus()
		})
		.catch((error) => {
			console.error(error.message)
			send(showAlertMessage(message.context))
		})
}

function connect() {
	socket = new WebSocket(`ws://127.0.0.1:${port}`)
	socket.addEventListener('open', () => {
		failures = 0
		send(registerMessage(registerEvent, uuid))
	})
	socket.addEventListener('message', (event) => {
		const message = parseMessage(event.data)
		if (message) handle(message)
	})
	socket.addEventListener('close', () => {
		setTimeout(connect, reconnectDelay(failures))
		failures += 1
	})
}

if (!port || !uuid || typeof WebSocket === 'undefined') {
	console.log('Presentation Stream Deck plugin. Point Stream Deck at this .sdPlugin folder. API:', api)
	process.exit(0)
}

connect()
pollTimer = setInterval(pollStatus, 1000)
