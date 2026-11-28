#!/usr/bin/env node
// Stream Deck plugin skeleton. Stream Deck launches this file with
// -port, -pluginUUID, and -registerEvent. Each key calls the Presentation HTTP API.

const args = Object.fromEntries(
	process.argv.slice(2).reduce((pairs, value, index, all) => {
		if (value.startsWith('-')) pairs.push([value.slice(1), all[index + 1]])
		return pairs
	}, [])
)

const port = args.port
const uuid = args.pluginUUID
const registerEvent = args.registerEvent || 'registerPlugin'
const api = process.env.PRESENTATION_API || 'http://127.0.0.1:8742'

const routes = {
	'com.quincyowen.presentation.next': '/v1/next',
	'com.quincyowen.presentation.previous': '/v1/previous',
	'com.quincyowen.presentation.clear': '/v1/clear',
	'com.quincyowen.presentation.play': '/v1/transport/play',
	'com.quincyowen.presentation.stop': '/v1/transport/stop',
	'com.quincyowen.presentation.loop': '/v1/transport/loop',
	'com.quincyowen.presentation.vamp': '/v1/transport/vamp',
	'com.quincyowen.presentation.fade': '/v1/transport/fade',
}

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
		const path = routes[message.action]
		if (path) call(path).catch((error) => console.error(error.message))
	}
})
