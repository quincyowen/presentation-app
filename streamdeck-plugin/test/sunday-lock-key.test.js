const { test } = require('node:test')
const assert = require('node:assert/strict')
const { sundayLockKeyRequest } = require('../com.quincyowen.presentation.sdPlugin/sunday-lock-key.js')

const key = (mode, extra = {}) => ({ event: 'keyDown', action: 'com.quincyowen.presentation.sundaylock', payload: { settings: { mode } }, ...extra })

test('off unlocks', () => {
	assert.deepEqual(sundayLockKeyRequest(key('off')), { path: '/v1/sunday-lock', body: { enabled: false } })
})

test('everything else locks', () => {
	assert.deepEqual(sundayLockKeyRequest(key('on')).body, { enabled: true })
	assert.deepEqual(sundayLockKeyRequest({ event: 'keyDown', action: 'com.quincyowen.presentation.sundaylock' }).body, { enabled: true })
	assert.deepEqual(sundayLockKeyRequest(key('OFF')).body, { enabled: true })
})

test('other events give null', () => {
	assert.equal(sundayLockKeyRequest(key('off', { event: 'keyUp' })), null)
})

test('only the word off unlocks', () => {
	const key = (mode) => ({ event: 'keyDown', action: 'com.quincyowen.presentation.sundaylock', payload: { settings: { mode } } })
	assert.deepEqual(sundayLockKeyRequest(key('0')).body, { enabled: true })
	assert.deepEqual(sundayLockKeyRequest(key(false)).body, { enabled: true })
})
