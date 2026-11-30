import { test } from 'node:test'
import assert from 'node:assert/strict'
import { inputSourceRequest } from '../src/input-source-request.js'

test('a source request', () => {
	assert.deepEqual(inputSourceRequest(' BOOTH (Cam 1) ', 'low'), { method: 'POST', path: '/v1/inputs/live', body: { kind: 'ndi', name: 'BOOTH (Cam 1)', bandwidth: 'lowest' } })
})

test('bandwidth is lowest or highest', () => {
	assert.equal(inputSourceRequest('X', 'full').body.bandwidth, 'highest')
	assert.equal(inputSourceRequest('X').body.bandwidth, 'highest')
	assert.equal(inputSourceRequest('X', 'lowest').body.bandwidth, 'lowest')
})

test('missing names give null', () => {
	assert.equal(inputSourceRequest('  '), null)
	assert.equal(inputSourceRequest(undefined, 'low'), null)
})
