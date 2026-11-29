import { test } from 'node:test'
import assert from 'node:assert/strict'
import { maskRequest } from '../src/mask.js'

test('defaults', () => {
	assert.deepEqual(maskRequest(), { method: 'POST', path: '/v1/mask', body: { enabled: true, inset: 0.08 } })
	assert.deepEqual(maskRequest(false), { method: 'POST', path: '/v1/mask', body: { enabled: false, inset: 0.08 } })
})

test('inset is a number clamped to 0...0.45', () => {
	assert.equal(maskRequest(true, '0.2').body.inset, 0.2)
	assert.equal(maskRequest(true, 0.9).body.inset, 0.45)
	assert.equal(maskRequest(true, -1).body.inset, 0)
	assert.equal(maskRequest(true, 'wide').body.inset, 0.08)
	assert.equal(maskRequest(true, 0).body.inset, 0)
})

test('only false turns the mask off', () => {
	assert.equal(maskRequest(0).body.enabled, true)
	assert.equal(maskRequest('false').body.enabled, true)
	assert.equal(maskRequest(null).body.enabled, true)
})
