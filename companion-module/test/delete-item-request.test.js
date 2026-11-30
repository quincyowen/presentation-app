import { test } from 'node:test'
import assert from 'node:assert/strict'
import { deleteItemRequest } from '../src/delete-item-request.js'

test('an id becomes a delete request', () => {
	assert.deepEqual(deleteItemRequest(' A1 '), { method: 'DELETE', path: '/v1/build/items/A1' })
	assert.deepEqual(deleteItemRequest(7), { method: 'DELETE', path: '/v1/build/items/7' })
})

test('ids are encoded', () => {
	assert.equal(deleteItemRequest('a b/c').path, '/v1/build/items/a%20b%2Fc')
})

test('missing ids give null', () => {
	assert.equal(deleteItemRequest(undefined), null)
	assert.equal(deleteItemRequest(null), null)
	assert.equal(deleteItemRequest('  '), null)
})
