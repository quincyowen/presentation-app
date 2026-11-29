#!/usr/bin/env node
// Stream Deck plugin skeleton. Stream Deck launches this file with
// -port, -pluginUUID, and -registerEvent. Each key calls the Presentation HTTP API.

const { parseArgs } = require('./args.js')
const { pathFor } = require('./routes.js')

const args = parseArgs(process.argv.slice(2))

const port = args.port
const uuid = args.pluginUUID
const registerEvent = args.registerEvent || 'registerPlugin'
const api = process.env.PRESENTATION_API || 'http://127.0.0.1:8742'

async function call(path) {
	await fetch(`${api}${path}`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: '{}' })
}

if (!port || !uuid || typeof WebSocket === 'undefined') {
	console.log('Presentation Stream Deck skeleton. Point Stream Deck at this .sdPlugin folder. API:', api)
	process.exit(0)
}

const socket = new WebSocket(`ws://127.0.0.1:${port}`)
socket.addEventListener('open', () => {
	socket.send(JSON.stringify({ event: registerEvent, uuid }))
})
socket.addEventListener('message', (event) => {
	let message
	try {
		message = JSON.parse(event.data)
	} catch {
		return
	}
	if (message.event === 'keyDown') {
		const path = pathFor(message.action)
		if (path) call(path).catch((error) => console.error(error.message))
	}
})
