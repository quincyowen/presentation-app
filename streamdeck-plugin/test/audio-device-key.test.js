const { test } = require('node:test')
const assert = require('node:assert/strict')
const { audioDeviceKeyRequest } = require('../com.quincyowen.presentation.sdPlugin/audio-device-key.js')

const key = (id, extra = {}) => ({ event: 'keyDown', action: 'com.quincyowen.presentation.audiodevice', payload: { settings: { id } }, ...extra })

test('a device key', () => {
	assert.deepEqual(audioDeviceKeyRequest(key('73')), { path: '/v1/audio/device', body: { id: 73 } })
	assert.deepEqual(audioDeviceKeyRequest(key(0)).body, { id: 0 })
})

test('bad ids give null', () => {
	assert.equal(audioDeviceKeyRequest(key('')), null)
	assert.equal(audioDeviceKeyRequest(key('1.5')), null)
	assert.equal(audioDeviceKeyRequest(key(-1)), null)
	assert.equal(audioDeviceKeyRequest(key('x')), null)
	assert.equal(audioDeviceKeyRequest({ event: 'keyDown', action: 'com.quincyowen.presentation.audiodevice' }), null)
})

test('other events give null', () => {
	assert.equal(audioDeviceKeyRequest(key('3', { event: 'keyUp' })), null)
})
