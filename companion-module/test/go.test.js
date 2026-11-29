import { test } from 'node:test'
import assert from 'node:assert/strict'
import { goToSlideRequest, goToItemRequest } from '../src/go.js'

test('go to slide', () => {
	assert.deepEqual(goToSlideRequest(3), { method: 'POST', path: '/v1/go', body: { slide: 3 } })
	assert.deepEqual(goToSlideRequest('7'), { method: 'POST', path: '/v1/go', body: { slide: 7 } })
	assert.equal(goToSlideRequest(2.9).body.slide, 2)
	assert.equal(goToSlideRequest(-4).body.slide, 0)
	assert.equal(goToSlideRequest('abc').body.slide, 0)
	assert.equal(goToSlideRequest(50000).body.slide, 9999)
})

test('go to plan item', () => {
	assert.deepEqual(goToItemRequest(5), { method: 'POST', path: '/v1/items/5/go', body: {} })
	assert.deepEqual(goToItemRequest('x'), { method: 'POST', path: '/v1/items/0/go', body: {} })
	assert.deepEqual(goToItemRequest(1.5), { method: 'POST', path: '/v1/items/1/go', body: {} })
})
