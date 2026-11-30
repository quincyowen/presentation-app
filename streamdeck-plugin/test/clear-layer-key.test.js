const { test } = require('node:test')
const assert = require('node:assert/strict')
const { clearLayerKeyRequest } = require('../com.quincyowen.presentation.sdPlugin/clear-layer-key.js')

const key = (layer, extra = {}) => ({ event: 'keyDown', action: 'com.quincyowen.presentation.clearlayer', payload: { settings: { layer } }, ...extra })

test('a layer key clears that layer', () => {
	assert.deepEqual(clearLayerKeyRequest(key('lowerThird')), { path: '/v1/layers/lowerThird/clear', body: {} })
	assert.equal(clearLayerKeyRequest(key('audio')).path, '/v1/layers/audio/clear')
})

test('unknown or missing layers give null', () => {
	assert.equal(clearLayerKeyRequest(key('Slide')), null)
	assert.equal(clearLayerKeyRequest({ event: 'keyDown', action: 'com.quincyowen.presentation.clearlayer' }), null)
})

test('other events and actions give null', () => {
	assert.equal(clearLayerKeyRequest(key('slide', { event: 'keyUp' })), null)
	assert.equal(clearLayerKeyRequest(key('slide', { action: 'com.quincyowen.presentation.next' })), null)
	assert.equal(clearLayerKeyRequest(null), null)
})
