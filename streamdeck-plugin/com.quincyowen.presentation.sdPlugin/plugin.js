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

const STATUS_ACTION = 'com.quincyowen.presentation.status'
const args = parseArgs(process.argv.slice(2))
const port = args.port
const uuid = args.pluginUUID
const registerEvent = args.registerEvent || 'registerPlugin'
const api = apiBase(process.env.PRESENTATION_API)

const statusContexts = new Set()
let socket = null
let failures = 0
let pollTimer = null

function send(text) {
	if (socket && socket.readyState === 1) socket.send(text)
}

async function call(path, body) {
	const response = await fetch(`${api}${path}`, postInit(body))
	if (!response.ok) throw new Error(`HTTP ${response.status}`)
}

async function pollStatus() {
	if (statusContexts.size === 0) return
	let title = ''
	try {
		const response = await fetch(`${api}/v1/live`)
		if (response.ok) title = slideTitle(await response.json())
	} catch {
		title = 'Offline'
	}
	for (const context of statusContexts) send(setTitleMessage(context, title))
}

function handle(message) {
	if (message.event === 'willAppear' && message.action === STATUS_ACTION) {
		statusContexts.add(message.context)
		pollStatus()
		return
	}
	if (message.event === 'willDisappear') {
		statusContexts.delete(message.context)
		return
	}
	if (message.event !== 'keyDown') return
	const go = goKeyRequest(message)
	const request = go || (pathFor(message.action) ? { path: pathFor(message.action), body: {} } : null)
	if (!request) return
	call(request.path, request.body)
		.then(() => send(showOkMessage(message.context)))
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
