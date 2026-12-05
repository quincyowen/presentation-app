import { afterEach, describe, expect, it } from 'vitest'
import { ACTION_IDS, actionRequest, type ActionId, type ActionOptions } from '../src/actions.js'
import { ControlClient, authorizationHeader, normalizeEndpoint } from '../src/client.js'
import { startMockServer, type MockServer } from './mock-server.js'

const OUTPUT = '6F9619FF-8B86-D011-B42D-00C04FC964FF'
const TOKEN = 'a'.repeat(64)

const CASES: Record<ActionId, { options?: Partial<ActionOptions>; method: string; path: string; body?: unknown }> = {
	next: { method: 'POST', path: '/v1/next', body: {} },
	previous: { method: 'POST', path: '/v1/previous', body: {} },
	go_slide: { options: { slide: 4 }, method: 'POST', path: '/v1/go', body: { slide: 4 } },
	go_item: { options: { item: 2 }, method: 'POST', path: '/v1/items/2/go', body: {} },
	clear_words: { method: 'POST', path: '/v1/cues/clear-lyrics/fire', body: {} },
	clear_background: { method: 'POST', path: '/v1/layers/background/clear', body: {} },
	clear_logo: { method: 'POST', path: '/v1/logo', body: { enabled: false } },
	clear_all: { method: 'POST', path: '/v1/clear', body: {} },
	apply_look: { options: { look: 'Lower third' }, method: 'POST', path: '/v1/look', body: { name: 'Lower third' } },
	fire_macro: { options: { cue: 'blackout' }, method: 'POST', path: '/v1/cues/blackout/fire', body: {} },
	timer_start: {
		options: { name: ' Sermon ', mode: 'countdown', seconds: 1500 },
		method: 'POST',
		path: '/v1/timers',
		body: { name: 'Sermon', mode: 'countdown', seconds: 1500 },
	},
	timer_stop: { options: { name: 'Walk in' }, method: 'DELETE', path: '/v1/timers/Walk%20in' },
	timer_reset: {
		options: { name: 'Sermon', mode: 'countdown', seconds: 1500 },
		method: 'POST',
		path: '/v1/timers',
		body: { name: 'Sermon', mode: 'countdown', seconds: 1500 },
	},
	toggle_logo: { method: 'POST', path: '/v1/logo', body: {} },
	set_background: {
		options: { media: 'Sky One', scope: 'slide' },
		method: 'POST',
		path: '/v1/media/Sky%20One/background',
		body: { scope: 'slide' },
	},
	route_output: {
		options: { output: OUTPUT, receiver: 'living-room', receiverName: 'Lobby', resolution: '1080p', frameRate: 60 },
		method: 'POST',
		path: `/v1/outputs/${OUTPUT}/route`,
		body: { receiver: 'living-room', name: 'Lobby', resolution: '1080p', frame_rate: 60 },
	},
}

describe('control routes', () => {
	let server: MockServer | undefined

	afterEach(async () => {
		await server?.close()
		server = undefined
	})

	it('covers every action', () => {
		expect(Object.keys(CASES).sort()).toEqual([...ACTION_IDS].sort())
	})

	it('posts each action to the routes the app implements', async () => {
		server = await startMockServer()
		const client = new ControlClient(normalizeEndpoint({ host: '127.0.0.1', port: server.port, token: TOKEN }))
		for (const id of ACTION_IDS) {
			const expected = CASES[id]
			const request = actionRequest(id, expected.options)
			expect(request.method).toBe(expected.method)
			expect(request.path).toBe(expected.path)
			expect(request.body ?? null).toEqual(expected.body ?? null)
			const result = await client.send(request)
			expect(result.status).toBe(200)
		}
		expect(server.requests).toHaveLength(ACTION_IDS.length)
		for (const [index, id] of ACTION_IDS.entries()) {
			const recorded = server.requests[index]
			expect(recorded?.method).toBe(CASES[id].method)
			expect(recorded?.path).toBe(CASES[id].path)
			expect(recorded?.body).toEqual(CASES[id].body ?? null)
			expect(recorded?.authorization).toBe(`Bearer ${TOKEN}`)
		}
	})

	it('sends a look to one output when an output id is set', () => {
		expect(actionRequest('apply_look', { look: 'Lobby', output: OUTPUT })).toEqual({
			method: 'POST',
			path: `/v1/outputs/${OUTPUT}/preset`,
			body: { name: 'Lobby' },
		})
	})

	it('refuses a route or a background that the API cannot address', () => {
		expect(() => actionRequest('route_output', { output: 'main', receiver: 'tv' })).toThrow(/output id/)
		expect(() => actionRequest('set_background', { media: '  ' })).toThrow(/media id/)
		expect(() => actionRequest('fire_macro', { cue: 'made-up' })).toThrow(/Cue/)
	})

	it('omits the pairing header when the token is blank or contains spaces', () => {
		expect(authorizationHeader('')).toBeUndefined()
		expect(authorizationHeader('not a token')).toBeUndefined()
		expect(authorizationHeader(TOKEN)).toBe(`Bearer ${TOKEN}`)
	})
})
