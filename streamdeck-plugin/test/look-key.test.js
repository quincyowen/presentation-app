const { test } = require('node:test')
const assert = require('node:assert/strict')
const { lookKeyRequest } = require('../com.quincyowen.presentation.sdPlugin/look-key.js')

const key = (look, extra = {}) => ({ event: 'keyDown', action: 'com.quincyowen.presentation.look', payload: { settings: { look } }, ...extra })

test('a look key picks the look', () => {
	assert.deepEqual(lookKeyRequest(key(' Worship ')), { path: '/v1/look', body: { name: 'Worship' } })
})

test('blank or missing look gives null', () => {
	assert.equal(lookKeyRequest(key('')), null)
	assert.equal(lookKeyRequest({ event: 'keyDown', action: 'com.quincyowen.presentation.look' }), null)
})

test('other events give null', () => {
	assert.equal(lookKeyRequest(key('Worship', { event: 'keyUp' })), null)
	assert.equal(lookKeyRequest(key('Worship', { action: 'com.quincyowen.presentation.cue' })), null)
	assert.equal(lookKeyRequest(undefined), null)
})
