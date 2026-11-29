import { test } from 'node:test'
import assert from 'node:assert/strict'
import { variableValues } from '../src/variables.js'

test('fills every variable from /v1/live and /v1/transport', () => {
	const live = { liveIndex: 2, previewIndex: 3, slideCount: 9, service: 'Sunday', live: { title: 'Holy', section: 'CHORUS' } }
	const transport = { section: 'Verse', queued: 'Bridge', playing: true }
	assert.deepEqual(variableValues(live, transport), {
		live_title: 'Holy',
		live_section: 'CHORUS',
		live_index: 2,
		preview_index: 3,
		slide_count: 9,
		service: 'Sunday',
		track_section: 'Verse',
		track_queued: 'Bridge',
		track_playing: 'yes',
	})
})

test('missing data gives empty values', () => {
	const empty = { live_title: '', live_section: '', live_index: 0, preview_index: 0, slide_count: 0, service: '', track_section: '', track_queued: '', track_playing: 'no' }
	assert.deepEqual(variableValues(undefined, undefined), empty)
	assert.deepEqual(variableValues(null, null), empty)
	assert.deepEqual(variableValues({ liveIndex: '4' }, { playing: 'true' }), empty)
})
