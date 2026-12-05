import { describe, expect, it } from 'vitest'
import { isLivePayload, itemLive, layerActive, parseLive, parseTimers, timerOverrun, variableValues } from '../src/state.js'

const liveJSON = {
	liveIndex: 1,
	previewIndex: 2,
	slideCount: 4,
	service: 'Sunday Morning',
	logo: true,
	itemIndex: 2,
	cleared: ['slide', 'lowerThird'],
	live: { title: 'Amazing Grace', item: 2, lines: ['Amazing grace', 'how sweet the sound'] },
	preview: { title: 'John 1', item: 3, lines: ['In the beginning'] },
}

describe('live state', () => {
	const live = parseLive(liveJSON)

	it('reads the current slide, the next slide, and the item title', () => {
		const values = variableValues(live, parseTimers({ timers: [{ name: 'Sermon', text: '-0:05', overrun: true }] }))
		expect(values.current_slide).toBe('Amazing grace\nhow sweet the sound')
		expect(values.next_slide).toBe('In the beginning')
		expect(values.item_title).toBe('Amazing Grace')
		expect(values.timer).toBe('Sermon -0:05')
		expect(values.timer_sermon).toBe('-0:05')
	})

	it('treats a layer as active until it is in the cleared list, and the logo from its own flag', () => {
		expect(layerActive(live, 'background')).toBe(true)
		expect(layerActive(live, 'slide')).toBe(false)
		expect(layerActive(live, 'logo')).toBe(true)
		expect(itemLive(live, 2)).toBe(true)
		expect(itemLive(live, 1)).toBe(false)
	})

	it('only treats a live-state object as something a button can adopt', () => {
		expect(isLivePayload(liveJSON)).toBe(true)
		expect(isLivePayload({ timers: [] })).toBe(false)
		expect(isLivePayload([{ id: 'out' }])).toBe(false)
	})

	it('flags a named timer overrun and any overrun when the name is blank', () => {
		const timers = parseTimers({
			timers: [
				{ name: 'Sermon', text: '-0:05', overrun: true, mode: 'countdown' },
				{ name: 'Walk in', text: '4:30', overrun: false },
			],
		})
		expect(timerOverrun(timers, 'Sermon')).toBe(true)
		expect(timerOverrun(timers, 'Walk in')).toBe(false)
		expect(timerOverrun(timers, '')).toBe(true)
	})
})
