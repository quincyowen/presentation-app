const { test } = require('node:test')
const assert = require('node:assert/strict')
const { messageKeyRequest } = require('../com.quincyowen.presentation.sdPlugin/message-key.js')

const key = (template, extra = {}) => ({ event: 'keyDown', action: 'com.quincyowen.presentation.message', payload: { settings: { template } }, ...extra })

test('a message key', () => {
	assert.deepEqual(messageKeyRequest(key(' Parking lot full ')), { path: '/v1/messages', body: { template: 'Parking lot full' } })
})

test('empty or odd templates give null', () => {
	assert.equal(messageKeyRequest(key('')), null)
	assert.equal(messageKeyRequest(key('   ')), null)
	assert.equal(messageKeyRequest(key(5)), null)
	assert.equal(messageKeyRequest({ event: 'keyDown', action: 'com.quincyowen.presentation.message' }), null)
})

test('other events give null', () => {
	assert.equal(messageKeyRequest(key('Hi', { event: 'keyUp' })), null)
	assert.equal(messageKeyRequest(null), null)
})
