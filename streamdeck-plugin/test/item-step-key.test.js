const { test } = require('node:test')
const assert = require('node:assert/strict')
const { itemStepKeyRequest } = require('../com.quincyowen.presentation.sdPlugin/item-step-key.js')

const key = (direction, extra = {}) => ({ event: 'keyDown', action: 'com.quincyowen.presentation.itemstep', payload: { settings: { direction } }, ...extra })

test('previous item', () => {
	assert.deepEqual(itemStepKeyRequest(key('previous')), { path: '/v1/items/previous', body: {} })
})

test('everything else is next', () => {
	assert.deepEqual(itemStepKeyRequest(key('next')), { path: '/v1/items/next', body: {} })
	assert.deepEqual(itemStepKeyRequest({ event: 'keyDown', action: 'com.quincyowen.presentation.itemstep' }), { path: '/v1/items/next', body: {} })
	assert.deepEqual(itemStepKeyRequest(key('PREVIOUS')), { path: '/v1/items/next', body: {} })
})

test('other events give null', () => {
	assert.equal(itemStepKeyRequest(key('previous', { event: 'keyUp' })), null)
})

test('a missing message gives null', () => {
	assert.equal(itemStepKeyRequest(undefined), null)
})
