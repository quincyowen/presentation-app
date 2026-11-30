import { test } from 'node:test'
import assert from 'node:assert/strict'
import { transportToggleRequest } from '../src/transport-toggle.js'

test('loop, vamp and immediate', () => {
	assert.deepEqual(transportToggleRequest('loop', false), { method: 'POST', path: '/v1/transport/loop', body: { enabled: false } })
	assert.equal(transportToggleRequest('vamp', true).path, '/v1/transport/vamp')
	assert.equal(transportToggleRequest('immediate', true).path, '/v1/transport/immediate')
})

test('enabled unless exactly false', () => {
	assert.deepEqual(transportToggleRequest('vamp').body, { enabled: true })
	assert.deepEqual(transportToggleRequest('immediate', 0).body, { enabled: true })
})

test('other kinds give null', () => {
	assert.equal(transportToggleRequest('play', true), null)
	assert.equal(transportToggleRequest('Loop', true), null)
})
