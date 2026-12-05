import { createHash } from 'node:crypto'
import { createServer, type IncomingMessage, type Server } from 'node:http'
import type { Duplex } from 'node:stream'

export interface RecordedRequest {
	method: string
	path: string
	body: unknown
	authorization: string
	upgrade: boolean
}

export interface MockServer {
	port: number
	requests: RecordedRequest[]
	pushLive(json: unknown): void
	close(): Promise<void>
}

const WS_MAGIC = '258EAFA5-E914-47DA-95CA-C5AB0DC85B11'

const LIVE = {
	liveIndex: 1,
	previewIndex: 2,
	slideCount: 8,
	itemIndex: 3,
	logo: false,
	service: 'Sunday Morning',
	cleared: ['background'],
	live: { title: 'Amazing Grace', item: 3, lines: ['Amazing grace', 'how sweet the sound'] },
	preview: { title: 'Amazing Grace', item: 3, lines: ['That saved a wretch like me'] },
}

export function startMockServer(): Promise<MockServer> {
	const requests: RecordedRequest[] = []
	const sockets = new Set<Duplex>()
	const server = createServer((request, response) => {
		void readBody(request).then((body) => {
			requests.push({
				method: request.method ?? 'GET',
				path: request.url ?? '/',
				body,
				authorization: header(request, 'authorization'),
				upgrade: false,
			})
			const payload = payloadFor(request.url ?? '/')
			response.writeHead(200, { 'content-type': 'application/json' })
			response.end(JSON.stringify(payload))
		})
	})
	server.on('upgrade', (request, socket) => {
		const key = header(request, 'sec-websocket-key')
		const accept = createHash('sha1').update(key + WS_MAGIC).digest('base64')
		socket.write(
			`HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: ${accept}\r\n\r\n`,
		)
		sockets.add(socket)
		requests.push({
			method: 'GET',
			path: request.url ?? '/',
			body: null,
			authorization: header(request, 'authorization'),
			upgrade: true,
		})
		socket.on('close', () => sockets.delete(socket))
		socket.on('error', () => sockets.delete(socket))
	})
	return new Promise((resolve) => {
		server.listen(0, '127.0.0.1', () => {
			const address = server.address()
			if (!address || typeof address === 'string') throw new Error('Mock server has no port')
			resolve({
				port: address.port,
				requests,
				pushLive(json) {
					const frame = wsFrame(JSON.stringify(json))
					for (const socket of sockets) socket.write(frame)
				},
				close: () => closeServer(server, sockets),
			})
		})
	})
}

function payloadFor(path: string): unknown {
	if (path === '/v1/live') return LIVE
	if (path === '/v1/timers') {
		return { timers: [{ name: 'Sermon', mode: 'countdown', text: '4:30', overrun: false }] }
	}
	if (path === '/v1/presets') return { presets: [{ id: 'audience', name: 'Audience' }] }
	if (path === '/v1/cues') return { cues: [{ id: 'blackout', name: 'Blackout' }] }
	if (path === '/v1/media') return { media: [{ id: 'still', name: 'Still' }] }
	if (path === '/v1/outputs') return { outputs: [{ id: '6F9619FF-8B86-D011-B42D-00C04FC964FF', name: 'Main' }] }
	return { ok: true, ...LIVE }
}

function header(request: IncomingMessage, name: string): string {
	const value = request.headers[name]
	return Array.isArray(value) ? value.join(', ') : value ?? ''
}

function readBody(request: IncomingMessage): Promise<unknown> {
	return new Promise((resolve) => {
		const chunks: Buffer[] = []
		request.on('data', (chunk: Buffer) => chunks.push(chunk))
		request.on('end', () => {
			const text = Buffer.concat(chunks).toString('utf8')
			if (!text) {
				resolve(null)
				return
			}
			try {
				resolve(JSON.parse(text) as unknown)
			} catch {
				resolve(text)
			}
		})
	})
}

function wsFrame(text: string): Buffer {
	const payload = Buffer.from(text)
	if (payload.length < 126) return Buffer.concat([Buffer.from([0x81, payload.length]), payload])
	const header = Buffer.alloc(4)
	header[0] = 0x81
	header[1] = 126
	header.writeUInt16BE(payload.length, 2)
	return Buffer.concat([header, payload])
}

function closeServer(server: Server, sockets: Set<Duplex>): Promise<void> {
	for (const socket of sockets) socket.destroy()
	return new Promise((resolve, reject) => {
		server.close((error) => (error ? reject(error) : resolve()))
	})
}
