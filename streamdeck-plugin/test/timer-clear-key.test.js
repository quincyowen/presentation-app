const { test } = require('node:test')
const assert = require('node:assert/strict')
const { timerClearKeyRequest } = require('../com.quincyowen.presentation.sdPlugin/timer-clear-key.js')

const key = (name, extra = {}) => ({ event: 'keyDown', action: 'com.quincyowen.presentation.timerclear', payload: { settings: { name } }, ...extra })

test('a clear timer key', () => {
	assert.deepEqual(timerClearKeyRequest(key(' Sermon ')), { method: 'DELETE', path: '/v1/timers/Sermon' })
	assert.deepEqual(timerClearKeyRequest(key('Walk in')), { method: 'DELETE', path: '/v1/timers/Walk%20in' })
})

test('bad names give null', () => {
	assert.equal(timerClearKeyRequest(key('')), null)
	assert.equal(timerClearKeyRequest(key(5)), null)
	assert.equal(timerClearKeyRequest({ event: 'keyDown', action: 'com.quincyowen.presentation.timerclear' }), null)
})

test('other events give null', () => {
	assert.equal(timerClearKeyRequest(key('Sermon', { event: 'keyUp' })), null)
})

test('a missing message gives null', () => {
	assert.equal(timerClearKeyRequest(undefined), null)
})
