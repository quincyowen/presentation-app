import { test } from 'node:test'
import assert from 'node:assert/strict'
import { liveInputRequest, normalizeBandwidth } from '../src/live-input.js'

test('full bandwidth is the default', () => {
	assert.deepEqual(liveInputRequest({ address: '192.168.1.25' }), {
		method: 'POST',
		path: '/v1/inputs/live',
		body: { kind: 'ndi', address: '192.168.1.25', bandwidth: 'highest' },
	})
})

test('low bandwidth maps to lowest and the address is trimmed', () => {
	assert.deepEqual(liveInputRequest({ address: '  192.168.1.25:5961 ', bandwidth: 'low' }), {
		method: 'POST',
		path: '/v1/inputs/live',
		body: { kind: 'ndi', address: '192.168.1.25:5961', bandwidth: 'lowest' },
	})
})

test('normalizeBandwidth', () => {
	assert.equal(normalizeBandwidth('low'), 'lowest')
	assert.equal(normalizeBandwidth(' LOW '), 'lowest')
	assert.equal(normalizeBandwidth('lowest'), 'lowest')
	assert.equal(normalizeBandwidth('full'), 'highest')
	assert.equal(normalizeBandwidth('highest'), 'highest')
	assert.equal(normalizeBandwidth(undefined), 'highest')
	assert.equal(normalizeBandwidth('banana'), 'highest')
})

test('an empty address throws', () => {
	assert.throws(() => liveInputRequest({ address: '   ' }), /NDI address is required/)
	assert.throws(() => liveInputRequest({}), /NDI address is required/)
	assert.throws(() => liveInputRequest(), /NDI address is required/)
})
