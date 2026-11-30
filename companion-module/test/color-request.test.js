import { test } from 'node:test'
import assert from 'node:assert/strict'
import { layerColorRequest } from '../src/color-request.js'

test('0-255 values become 0-1', () => {
	assert.deepEqual(layerColorRequest('screenColor', 255, 0, 51), { method: 'POST', path: '/v1/layers/screenColor/color', body: { r: 1, g: 0, b: 0.2, a: 1 } })
	assert.deepEqual(layerColorRequest('background', '255', 102, 0).body, { r: 1, g: 0.4, b: 0, a: 1 })
})

test('values are clamped and bad values are 0', () => {
	assert.deepEqual(layerColorRequest('screenColor', 300, -5, 'x').body, { r: 1, g: 0, b: 0, a: 1 })
})

test('only screenColor and background', () => {
	assert.equal(layerColorRequest('slide', 1, 2, 3), null)
	assert.equal(layerColorRequest(undefined, 1, 2, 3), null)
})
