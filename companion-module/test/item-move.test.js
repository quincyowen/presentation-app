import { test } from 'node:test'
import assert from 'node:assert/strict'
import { moveItemRequest } from '../src/item-move.js'

test('a move request', () => {
	assert.deepEqual(moveItemRequest(' item-3 ', -1), { method: 'POST', path: '/v1/build/items/move', body: { id: 'item-3', direction: -1 } })
})

test('direction is -1 or 1', () => {
	assert.equal(moveItemRequest('a', -7).body.direction, -1)
	assert.equal(moveItemRequest('a', 5).body.direction, 1)
	assert.equal(moveItemRequest('a', 'up').body.direction, 1)
	assert.equal(moveItemRequest('a').body.direction, 1)
})

test('missing id gives null', () => {
	assert.equal(moveItemRequest('', 1), null)
	assert.equal(moveItemRequest(null, 1), null)
})
