import { test } from 'node:test'
import assert from 'node:assert/strict'
import { layerTextRequest } from '../src/text-request.js'

test('text layers', () => {
	assert.deepEqual(layerTextRequest('announcements', 'Coffee after service'), { method: 'POST', path: '/v1/layers/announcements/text', body: { text: 'Coffee after service' } })
	assert.deepEqual(layerTextRequest('overlay', 42), { method: 'POST', path: '/v1/layers/overlay/text', body: { text: '42' } })
	assert.deepEqual(layerTextRequest('messages', undefined), { method: 'POST', path: '/v1/layers/messages/text', body: { text: '' } })
})

test('other layers return null', () => {
	assert.equal(layerTextRequest('slide', 'x'), null)
	assert.equal(layerTextRequest('Overlay', 'x'), null)
	assert.equal(layerTextRequest(undefined, 'x'), null)
})
