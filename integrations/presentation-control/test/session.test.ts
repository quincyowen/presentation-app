import { afterEach, describe, expect, it } from 'vitest'
import { ControlClient, POLL_INTERVAL_MS, normalizeEndpoint } from '../src/client.js'
import { ShowSession } from '../src/session.js'
import { startMockServer, type MockServer } from './mock-server.js'

describe('show session', () => {
	let server: MockServer | undefined
	let session: ShowSession | undefined

	afterEach(async () => {
		session?.stop()
		session = undefined
		await server?.close()
		server = undefined
	})

	it('polls live state and timers at 4 Hz when a pairing token is set', async () => {
		server = await startMockServer()
		const client = new ControlClient(
			normalizeEndpoint({ host: '127.0.0.1', port: server.port, token: 'abc123' }),
		)
		session = new ShowSession(client)
		await session.tick()
		expect(POLL_INTERVAL_MS).toBe(250)
		expect(session.snapshot.connected).toBe(true)
		expect(session.snapshot.live.current.text).toContain('Amazing grace')
		expect(session.snapshot.timers[0]?.text).toBe('4:30')
		expect(server.requests.some((request) => request.upgrade)).toBe(false)
		expect(server.requests.some((request) => request.path === '/v1/live' && request.authorization === 'Bearer abc123')).toBe(true)
		expect(server.requests.some((request) => request.path === '/v1/timers')).toBe(true)
	})

	it('takes live state from the event socket and still polls timers', async () => {
		server = await startMockServer()
		const client = new ControlClient(normalizeEndpoint({ host: '127.0.0.1', port: server.port, token: '' }))
		session = new ShowSession(client)
		session.start()
		await waitFor(() => server?.requests.some((request) => request.upgrade && request.path === '/v1/events') === true)
		server.pushLive({
			liveIndex: 0,
			previewIndex: 1,
			slideCount: 2,
			itemIndex: 0,
			logo: true,
			cleared: [],
			live: { title: 'Doxology', item: 0, lines: ['Praise God'] },
			preview: { title: 'Doxology', item: 0, lines: ['from whom'] },
		})
		await waitFor(() => session?.snapshot.live.current.title === 'Doxology')
		expect(session.snapshot.live.logo).toBe(true)
		expect(session.snapshot.live.current.text).toBe('Praise God')
		await waitFor(() => server?.requests.some((request) => request.path === '/v1/timers') === true)
	})
})

async function waitFor(predicate: () => boolean): Promise<void> {
	const started = Date.now()
	while (!predicate()) {
		if (Date.now() - started > 2000) throw new Error('Timed out waiting for the mock server')
		await new Promise((resolve) => setTimeout(resolve, 20))
	}
}
