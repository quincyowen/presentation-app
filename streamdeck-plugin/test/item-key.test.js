const { test } = require('node:test')
const assert = require('node:assert/strict')
const { itemKeyRequest } = require('../com.quincyowen.presentation.sdPlugin/item-key.js')

const key = (item, extra = {}) => ({ event: 'keyDown', action: 'com.quincyowen.presentation.item', payload: { settings: { item } }, ...extra })

test('an item key goes to that plan item, including 0', () => {
	assert.deepEqual(itemKeyRequest(key('3')), { path: '/v1/items/3/go', body: {} })
	assert.deepEqual(itemKeyRequest(key(0)), { path: '/v1/items/0/go', body: {} })
	assert.equal(itemKeyRequest(key('0')).path, '/v1/items/0/go')
})

test('bad or missing items give null', () => {
	assert.equal(itemKeyRequest(key('')), null)
	assert.equal(itemKeyRequest(key(-1)), null)
	assert.equal(itemKeyRequest(key(2.5)), null)
	assert.equal(itemKeyRequest({ event: 'keyDown', action: 'com.quincyowen.presentation.item' }), null)
})

test('other events give null', () => {
	assert.equal(itemKeyRequest(key(1, { event: 'keyUp' })), null)
	assert.equal(itemKeyRequest(undefined), null)
})
