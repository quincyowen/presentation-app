const { test } = require('node:test')
const assert = require('node:assert/strict')
const { inputKeyRequest } = require('../com.quincyowen.presentation.sdPlugin/input-key.js')

const key = (settings, extra = {}) => ({ event: 'keyDown', action: 'com.quincyowen.presentation.input', payload: { settings }, ...extra })

test('an input key switches the live input', () => {
	assert.deepEqual(inputKeyRequest(key({ source: ' BOOTH (Cam 1) ' })), { path: '/v1/inputs/live', body: { kind: 'ndi', name: 'BOOTH (Cam 1)', bandwidth: 'highest' } })
})

test('low bandwidth only when exactly true', () => {
	assert.equal(inputKeyRequest(key({ source: 'X', low: true })).body.bandwidth, 'lowest')
	assert.equal(inputKeyRequest(key({ source: 'X', low: 'yes' })).body.bandwidth, 'highest')
})

test('missing sources and other events give null', () => {
	assert.equal(inputKeyRequest(key({ source: '  ' })), null)
	assert.equal(inputKeyRequest({ event: 'keyDown', action: 'com.quincyowen.presentation.input' }), null)
	assert.equal(inputKeyRequest(key({ source: 'X' }, { event: 'keyUp' })), null)
})
