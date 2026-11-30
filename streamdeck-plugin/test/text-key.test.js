const { test } = require('node:test')
const assert = require('node:assert/strict')
const { layerTextKeyRequest } = require('../com.quincyowen.presentation.sdPlugin/text-key.js')

const key = (settings, extra = {}) => ({ event: 'keyDown', action: 'com.quincyowen.presentation.text', payload: { settings }, ...extra })

test('a text key sets layer text', () => {
	assert.deepEqual(layerTextKeyRequest(key({ layer: 'overlay', text: ' Welcome! ' })), { path: '/v1/layers/overlay/text', body: { text: 'Welcome!' } })
	assert.deepEqual(layerTextKeyRequest(key({ layer: 'messages' })).body, { text: '' })
	assert.equal(layerTextKeyRequest(key({ layer: 'announcements', text: 'a'.repeat(250) })).body.text, 'a'.repeat(200))
})

test('other layers give null', () => {
	assert.equal(layerTextKeyRequest(key({ layer: 'slide', text: 'x' })), null)
	assert.equal(layerTextKeyRequest({ event: 'keyDown', action: 'com.quincyowen.presentation.text' }), null)
})

test('other events give null', () => {
	assert.equal(layerTextKeyRequest(key({ layer: 'overlay', text: 'x' }, { event: 'keyUp' })), null)
	assert.equal(layerTextKeyRequest(null), null)
})
