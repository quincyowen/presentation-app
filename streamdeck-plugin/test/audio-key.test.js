const { test } = require('node:test')
const assert = require('node:assert/strict')
const { audioKeyRequest } = require('../com.quincyowen.presentation.sdPlugin/audio-key.js')

const key = (mode, extra = {}) => ({ event: 'keyDown', action: 'com.quincyowen.presentation.audio', payload: { settings: { mode } }, ...extra })

test('stop and bed keys', () => {
	assert.deepEqual(audioKeyRequest(key('stop')), { path: '/v1/audio/stop', body: {} })
	assert.deepEqual(audioKeyRequest(key('bed')), { path: '/v1/audio/play', body: { bed: true } })
})

test('everything else plays', () => {
	assert.deepEqual(audioKeyRequest(key('play')), { path: '/v1/audio/play', body: { bed: false } })
	assert.deepEqual(audioKeyRequest({ event: 'keyDown', action: 'com.quincyowen.presentation.audio' }), { path: '/v1/audio/play', body: { bed: false } })
	assert.deepEqual(audioKeyRequest(key('STOP')), { path: '/v1/audio/play', body: { bed: false } })
})

test('other events give null', () => {
	assert.equal(audioKeyRequest(key('stop', { event: 'keyUp' })), null)
	assert.equal(audioKeyRequest(key('stop', { action: 'other' })), null)
})
