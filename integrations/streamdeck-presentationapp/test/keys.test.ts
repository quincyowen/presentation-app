import { readFileSync } from 'node:fs'
import { describe, expect, it } from 'vitest'
import { ACTION_IDS, actionRequest, parseLive, parseTimers, slideTitle, timerTitle } from 'presentation-control'
import { ControlClient, normalizeEndpoint } from 'presentation-control'
import { startMockServer } from '../../presentation-control/test/mock-server.js'
import { KEYS } from '../src/keys.js'
import { titleFor } from '../src/titles.js'
import { emptySnapshot } from 'presentation-control'

const OUTPUT = '6F9619FF-8B86-D011-B42D-00C04FC964FF'

describe('Stream Deck actions', () => {
	it('matches the plugin manifest and the control actions', () => {
		const manifest = JSON.parse(
			readFileSync(new URL('../com.quincyowen.presentationapp.sdPlugin/manifest.json', import.meta.url), 'utf8'),
		) as { SDKVersion: number; Actions: { UUID: string }[] }
		expect(manifest.SDKVersion).toBe(2)
		expect(manifest.Actions.map((entry) => entry.UUID).sort()).toEqual(KEYS.map((key) => key.uuid).sort())
		for (const key of KEYS) {
			if (!key.actionId) continue
			expect(ACTION_IDS).toContain(key.actionId)
		}
	})

	it('sends the core actions to the mock server', async () => {
		const server = await startMockServer()
		try {
			const client = new ControlClient(normalizeEndpoint({ host: '127.0.0.1', port: server.port, token: 'deck-token' }))
			const settings: Record<string, Record<string, unknown>> = {
				go_slide: { slide: 1 },
				go_item: { item: 1 },
				apply_look: { look: 'Audience' },
				fire_macro: { cue: 'clear-all' },
				timer_start: { name: 'Sermon', mode: 'countdown', seconds: 60 },
				timer_stop: { name: 'Sermon' },
				timer_reset: { name: 'Sermon', mode: 'countdown', seconds: 60 },
				set_background: { media: 'still', scope: 'item' },
				route_output: { output: OUTPUT, receiver: 'lobby-tv', receiverName: 'Lobby', resolution: '1080p', frameRate: 30 },
			}
			for (const key of KEYS) {
				if (!key.actionId) continue
				const result = await client.send(actionRequest(key.actionId as never, settings[key.actionId]))
				expect(result.status, key.actionId).toBe(200)
			}
			expect(server.requests.every((request) => request.authorization === 'Bearer deck-token')).toBe(true)
			expect(server.requests.map((request) => request.path)).toEqual(
				expect.arrayContaining(['/v1/next', '/v1/previous', '/v1/go', '/v1/items/1/go', '/v1/logo', '/v1/clear', `/v1/outputs/${OUTPUT}/route`]),
			)
		} finally {
			await server.close()
		}
	})

	it('builds live titles for the current slide and a timer', () => {
		const snapshot = emptySnapshot()
		snapshot.live = parseLive({
			itemIndex: 0,
			logo: false,
			cleared: [],
			live: { title: 'Amazing Grace', item: 0, lines: ['Amazing grace', 'how sweet the sound'] },
			preview: { title: 'Next', lines: ['the next line'] },
		})
		snapshot.timers = parseTimers({ timers: [{ name: 'Sermon', text: '12:00', overrun: false }] })
		expect(slideTitle(snapshot.live)).toContain('Amazing grace')
		expect(timerTitle(snapshot.timers, 'Sermon')).toBe('Sermon\n12:00')
		expect(titleFor('slide', {}, snapshot)).toContain('Amazing grace')
		expect(titleFor('timer', { name: 'Sermon' }, snapshot)).toBe('Sermon\n12:00')
	})
})
