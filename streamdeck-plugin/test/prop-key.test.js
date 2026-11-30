const { test } = require('node:test')
const assert = require('node:assert/strict')
const { propKeyRequest } = require('../com.quincyowen.presentation.sdPlugin/prop-key.js')

const key = (prop, extra = {}) => ({ event: 'keyDown', action: 'com.quincyowen.presentation.prop', payload: { settings: { prop } }, ...extra })

test('a prop key shows the prop', () => {
	assert.deepEqual(propKeyRequest(key(' Giving QR ')), { path: '/v1/props', body: { name: 'Giving QR' } })
})

test('blank or missing props give null', () => {
	assert.equal(propKeyRequest(key('')), null)
	assert.equal(propKeyRequest({ event: 'keyDown', action: 'com.quincyowen.presentation.prop' }), null)
})

test('other events give null', () => {
	assert.equal(propKeyRequest(key('Logo', { event: 'keyUp' })), null)
	assert.equal(propKeyRequest(key('Logo', { action: 'com.quincyowen.presentation.look' })), null)
	assert.equal(propKeyRequest(undefined), null)
})
