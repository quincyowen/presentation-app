import { test } from 'node:test'
import assert from 'node:assert/strict'
import { transportJumpRequest } from '../src/transport-jump.js'

test('a section jump request', () => {
	assert.deepEqual(transportJumpRequest(' Chorus ', true), { method: 'POST', path: '/v1/transport/jump', body: { section: 'Chorus', immediate: true } })
})

test('immediate only when exactly true', () => {
	assert.deepEqual(transportJumpRequest('Bridge', 'yes').body, { section: 'Bridge', immediate: false })
	assert.equal(transportJumpRequest('Bridge').body.immediate, false)
})

test('missing or blank section gives null', () => {
	assert.equal(transportJumpRequest(undefined), null)
	assert.equal(transportJumpRequest('   ', true), null)
})
