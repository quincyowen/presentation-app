import { test } from 'node:test'
import assert from 'node:assert/strict'
import { parseLive, isLayerCleared } from '../src/live-state.js'

const EMPTY = { title: '', section: '', liveIndex: 0, previewIndex: 0, slideCount: 0, service: '', cleared: [] }

test('parses a full /v1/live response', () => {
	const json = {
		liveIndex: 3,
		previewIndex: 4,
		slideCount: 12,
		service: 'Sunday 9am',
		live: { title: 'Amazing Grace', section: 'VERSE 2', lines: ['a'] },
		preview: { title: 'Amazing Grace', section: 'CHORUS' },
		cleared: ['lowerThird', 'audio'],
	}
	assert.deepEqual(parseLive(json), {
		title: 'Amazing Grace',
		section: 'VERSE 2',
		liveIndex: 3,
		previewIndex: 4,
		slideCount: 12,
		service: 'Sunday 9am',
		cleared: ['lowerThird', 'audio'],
	})
})

test('missing fields fall back to defaults', () => {
	assert.deepEqual(parseLive({}), EMPTY)
	assert.deepEqual(parseLive(null), EMPTY)
	assert.deepEqual(parseLive(undefined), EMPTY)
	assert.deepEqual(parseLive({ live: {}, cleared: 'slide' }), EMPTY)
})

test('isLayerCleared', () => {
	const state = parseLive({ cleared: ['slide', 'overlay'] })
	assert.equal(isLayerCleared(state, 'slide'), true)
	assert.equal(isLayerCleared(state, 'overlay'), true)
	assert.equal(isLayerCleared(state, 'background'), false)
	assert.equal(isLayerCleared(parseLive(null), 'slide'), false)
})
