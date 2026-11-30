const { test } = require('node:test')
const assert = require('node:assert/strict')
const { autoAdvanceKeyRequest } = require('../com.quincyowen.presentation.sdPlugin/auto-advance-key.js')

const key = (seconds, extra = {}) => ({ event: 'keyDown', action: 'com.quincyowen.presentation.autoadvance', payload: { settings: { seconds } }, ...extra })

test('an auto-advance key', () => {
	assert.deepEqual(autoAdvanceKeyRequest(key('8')), { path: '/v1/auto-advance', body: { seconds: 8 } })
	assert.equal(autoAdvanceKeyRequest(key(2.5)).body.seconds, 2.5)
})

test('missing or bad seconds turn it off, big values are capped', () => {
	assert.equal(autoAdvanceKeyRequest(key('')).body.seconds, 0)
	assert.deepEqual(autoAdvanceKeyRequest({ event: 'keyDown', action: 'com.quincyowen.presentation.autoadvance' }).body, { seconds: 0 })
	assert.equal(autoAdvanceKeyRequest(key('x')).body.seconds, 0)
	assert.equal(autoAdvanceKeyRequest(key(-3)).body.seconds, 0)
	assert.equal(autoAdvanceKeyRequest(key(9000)).body.seconds, 600)
})

test('other events give null', () => {
	assert.equal(autoAdvanceKeyRequest(key(5, { event: 'keyUp' })), null)
})
