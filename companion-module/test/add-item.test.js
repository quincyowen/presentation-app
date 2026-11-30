import { test } from 'node:test'
import assert from 'node:assert/strict'
import { addItemRequest } from '../src/add-item.js'

test('an add request', () => {
	assert.deepEqual(addItemRequest(' Welcome ', 'header'), { method: 'POST', path: '/v1/build/items', body: { title: 'Welcome', type: 'header' } })
	assert.equal(addItemRequest('Message', 'sermon').body.type, 'sermon')
})

test('missing or long titles', () => {
	assert.deepEqual(addItemRequest(undefined, 'song').body, { title: 'Item', type: 'song' })
	assert.equal(addItemRequest('a'.repeat(80)).body.title, 'a'.repeat(60))
})

test('unknown types become announcement', () => {
	assert.equal(addItemRequest('Offering', 'Song').body.type, 'announcement')
	assert.equal(addItemRequest('Offering').body.type, 'announcement')
})
