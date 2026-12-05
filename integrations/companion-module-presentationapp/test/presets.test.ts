import { describe, expect, it } from 'vitest'
import { ACTION_IDS, actionRequest } from 'presentation-control'
import { PAGE_PRESETS, PRESETS } from '../src/presets.js'
import { startMockServer } from '../../presentation-control/test/mock-server.js'
import { ControlClient, normalizeEndpoint } from 'presentation-control'

describe('15-key page', () => {
	it('has one preset for each key on a Stream Deck page', () => {
		expect(PAGE_PRESETS).toHaveLength(15)
		const ids = new Set(PAGE_PRESETS.map((preset) => preset.actionId))
		for (const id of [
			'next',
			'previous',
			'go_slide',
			'go_item',
			'clear_words',
			'clear_background',
			'clear_logo',
			'clear_all',
			'apply_look',
			'fire_macro',
			'timer_start',
			'timer_stop',
			'timer_reset',
			'toggle_logo',
			'set_background',
		]) {
			expect(ids.has(id as never)).toBe(true)
		}
		expect(PRESETS.some((preset) => preset.actionId === 'route_output' && !preset.page)).toBe(true)
	})

	it('runs the page actions against the mock server', async () => {
		const server = await startMockServer()
		try {
			const client = new ControlClient(normalizeEndpoint({ host: '127.0.0.1', port: server.port }))
			for (const preset of PAGE_PRESETS) {
				if (preset.actionId === 'set_background') continue
				expect(ACTION_IDS).toContain(preset.actionId)
				const result = await client.send(actionRequest(preset.actionId, preset.options))
				expect(result.status).toBe(200)
			}
			expect(server.requests.map((request) => request.path)).toContain('/v1/next')
			expect(server.requests.map((request) => request.path)).toContain('/v1/cues/clear-lyrics/fire')
			expect(server.requests.map((request) => request.path)).toContain('/v1/logo')
		} finally {
			await server.close()
		}
	})
})
