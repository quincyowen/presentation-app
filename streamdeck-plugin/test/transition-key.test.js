const { test } = require('node:test')
const assert = require('node:assert/strict')
const { transitionKeyRequest } = require('../com.quincyowen.presentation.sdPlugin/transition-key.js')

const key = (settings, extra = {}) => ({ event: 'keyDown', action: 'com.quincyowen.presentation.transition', payload: { settings }, ...extra })

test('a transition key', () => {
	assert.deepEqual(transitionKeyRequest(key({ layer: 'slide', kind: 'wipe', duration: '1.5' })), { path: '/v1/layers/slide/transition', body: { kind: 'wipe', duration: 1.5 } })
	assert.deepEqual(transitionKeyRequest(key({ layer: 'overlay' })).body, { kind: 'dissolve', duration: 0.5 })
})

test('big durations clamp to 10', () => {
	assert.deepEqual(transitionKeyRequest(key({ layer: 'slide', kind: 'fade', duration: 30 })).body, { kind: 'dissolve', duration: 10 })
})

test('empty, zero, negative and junk durations', () => {
	assert.equal(transitionKeyRequest(key({ layer: 'slide', duration: '' })).body.duration, 0.5)
	assert.equal(transitionKeyRequest(key({ layer: 'slide', duration: 0 })).body.duration, 0)
	assert.equal(transitionKeyRequest(key({ layer: 'slide', duration: -2 })).body.duration, 0)
	assert.equal(transitionKeyRequest(key({ layer: 'slide', duration: 'x' })).body.duration, 0.5)
})

test('bad layers and other events give null', () => {
	assert.equal(transitionKeyRequest(key({ layer: 'audio' })), null)
	assert.equal(transitionKeyRequest({ event: 'keyDown', action: 'com.quincyowen.presentation.transition' }), null)
	assert.equal(transitionKeyRequest(key({ layer: 'slide' }, { event: 'keyUp' })), null)
})
