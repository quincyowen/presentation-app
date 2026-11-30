const { test } = require('node:test')
const assert = require('node:assert/strict')
const { maskKeyRequest } = require('../com.quincyowen.presentation.sdPlugin/mask-key.js')

const key = (settings, extra = {}) => ({ event: 'keyDown', action: 'com.quincyowen.presentation.mask', payload: { settings }, ...extra })

test('a mask key', () => {
	assert.deepEqual(maskKeyRequest(key({ enabled: true, inset: '0.1' })), { path: '/v1/mask', body: { enabled: true, inset: 0.1 } })
	assert.deepEqual(maskKeyRequest(key({})).body, { enabled: true, inset: 0.08 })
	assert.deepEqual(maskKeyRequest(key({ enabled: false, inset: '' })).body, { enabled: false, inset: 0.08 })
})

test('inset is clamped', () => {
	assert.equal(maskKeyRequest(key({ inset: 2 })).body.inset, 0.45)
	assert.equal(maskKeyRequest(key({ inset: -1 })).body.inset, 0)
	assert.equal(maskKeyRequest({ event: 'keyDown', action: 'com.quincyowen.presentation.mask' }).body.inset, 0.08)
})

test('other events give null', () => {
	assert.equal(maskKeyRequest(key({}, { event: 'keyUp' })), null)
	assert.equal(maskKeyRequest(null), null)
})
