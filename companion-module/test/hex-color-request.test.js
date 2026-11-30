import { test } from 'node:test'
import assert from 'node:assert/strict'
import { hexColorRequest } from '../src/hex-color-request.js'

test('a hex color request', () => {
	assert.deepEqual(hexColorRequest('screenColor', ' #1a2b3c '), { method: 'POST', path: '/v1/layers/screenColor/color', body: { hex: '#1A2B3C' } })
	assert.deepEqual(hexColorRequest('background', '000000ff').body, { hex: '#000000FF' })
})

test('bad hex gives null', () => {
	assert.equal(hexColorRequest('screenColor', '#12345'), null)
	assert.equal(hexColorRequest('screenColor', 'zzzzzz'), null)
	assert.equal(hexColorRequest('screenColor', undefined), null)
	assert.equal(hexColorRequest('screenColor', '##000000'), null)
})

test('other layers give null', () => {
	assert.equal(hexColorRequest('slide', '#000000'), null)
})
