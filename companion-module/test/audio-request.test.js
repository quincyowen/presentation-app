import { test } from 'node:test'
import assert from 'node:assert/strict'
import { audioRequest } from '../src/audio-request.js'

test('stop and bed', () => {
	assert.deepEqual(audioRequest('stop'), { method: 'POST', path: '/v1/audio/stop', body: {} })
	assert.deepEqual(audioRequest('bed'), { method: 'POST', path: '/v1/audio/play', body: { bed: true } })
})

test('everything else plays', () => {
	const play = { method: 'POST', path: '/v1/audio/play', body: { bed: false } }
	assert.deepEqual(audioRequest('play'), play)
	assert.deepEqual(audioRequest(undefined), play)
	assert.deepEqual(audioRequest('STOP'), play)
})
