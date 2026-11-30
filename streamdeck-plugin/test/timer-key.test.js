const { test } = require('node:test')
const assert = require('node:assert/strict')
const { timerKeyRequest } = require('../com.quincyowen.presentation.sdPlugin/timer-key.js')

const key = (settings, extra = {}) => ({ event: 'keyDown', action: 'com.quincyowen.presentation.timer', payload: { settings }, ...extra })

test('a timer key starts a countdown', () => {
	assert.deepEqual(timerKeyRequest(key({ name: ' Sermon ', minutes: '30' })), { path: '/v1/timers', body: { name: 'Sermon', mode: 'countdown', seconds: 1800 } })
	assert.deepEqual(timerKeyRequest(key({ minutes: 2.5 })).body, { name: 'Timer', mode: 'countdown', seconds: 150 })
})

test('bad minutes give null', () => {
	assert.equal(timerKeyRequest(key({ name: 'x', minutes: 0 })), null)
	assert.equal(timerKeyRequest(key({ name: 'x', minutes: 'x' })), null)
	assert.equal(timerKeyRequest({ event: 'keyDown', action: 'com.quincyowen.presentation.timer' }), null)
})

test('other events give null', () => {
	assert.equal(timerKeyRequest(key({ minutes: 5 }, { event: 'keyUp' })), null)
	assert.equal(timerKeyRequest(null), null)
})
