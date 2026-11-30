const { test } = require('node:test')
const assert = require('node:assert/strict')
const { colorKeyRequest } = require('../com.quincyowen.presentation.sdPlugin/color-key.js')

const key = (settings, extra = {}) => ({ event: 'keyDown', action: 'com.quincyowen.presentation.color', payload: { settings }, ...extra })

test('a color key sets the screen color', () => {
	assert.deepEqual(colorKeyRequest(key({ hex: '#00ff88' })), { path: '/v1/layers/screenColor/color', body: { hex: '#00FF88' } })
	assert.deepEqual(colorKeyRequest(key({ layer: 'background', hex: 'abcdef' })), { path: '/v1/layers/background/color', body: { hex: '#ABCDEF' } })
})

test('bad or missing hex gives null', () => {
	assert.equal(colorKeyRequest(key({ hex: '#12345' })), null)
	assert.equal(colorKeyRequest(key({})), null)
	assert.equal(colorKeyRequest({ event: 'keyDown', action: 'com.quincyowen.presentation.color' }), null)
})

test('other events give null', () => {
	assert.equal(colorKeyRequest(key({ hex: '000000' }, { event: 'keyUp' })), null)
})

test('a non-string hex gives null instead of throwing', () => {
	assert.equal(colorKeyRequest({ event: 'keyDown', action: 'com.quincyowen.presentation.color', payload: { settings: { hex: 336699 } } }), null)
})
