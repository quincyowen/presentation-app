import { test } from 'node:test'
import assert from 'node:assert/strict'
import { transportFadeRequest } from '../src/transport-fade.js'

test('seconds are sent', () => {
	assert.deepEqual(transportFadeRequest(4), { method: 'POST', path: '/v1/transport/fade', body: { seconds: 4 } })
	assert.deepEqual(transportFadeRequest('2.5').body, { seconds: 2.5 })
	assert.deepEqual(transportFadeRequest(0).body, { seconds: 0 })
})

test('seconds are clamped to 0...30', () => {
	assert.deepEqual(transportFadeRequest(90).body, { seconds: 30 })
	assert.deepEqual(transportFadeRequest(-1).body, { seconds: 0 })
})

test('missing or bad seconds send an empty body', () => {
	assert.deepEqual(transportFadeRequest().body, {})
	assert.deepEqual(transportFadeRequest('').body, {})
	assert.deepEqual(transportFadeRequest('  ').body, {})
	assert.deepEqual(transportFadeRequest('abc').body, {})
	assert.deepEqual(transportFadeRequest(null), { method: 'POST', path: '/v1/transport/fade', body: {} })
})
