import { test } from 'node:test'
import assert from 'node:assert/strict'
import { audioPlayRequest, audioStopRequest } from '../src/audio-request.js'

test('play request', () => {
	assert.deepEqual(audioPlayRequest(), { method: 'POST', path: '/v1/audio/play', body: { fadeIn: 0.4, bed: false } })
	assert.deepEqual(audioPlayRequest(2, true).body, { fadeIn: 2, bed: true })
	assert.deepEqual(audioPlayRequest(99, 'yes').body, { fadeIn: 10, bed: false })
})

test('stop request', () => {
	assert.deepEqual(audioStopRequest(null), { method: 'POST', path: '/v1/audio/stop', body: { fadeOut: 0.4 } })
	assert.deepEqual(audioStopRequest('1.5').body, { fadeOut: 1.5 })
})

test('fades are clamped and bad fades use 0.4', () => {
	assert.deepEqual(audioStopRequest(-3).body, { fadeOut: 0 })
	assert.deepEqual(audioStopRequest('x').body, { fadeOut: 0.4 })
})
