import { test } from 'node:test'
import assert from 'node:assert/strict'
import { itemStepRequest } from '../src/item-step-request.js'

test('previous', () => {
	assert.deepEqual(itemStepRequest('previous'), { method: 'POST', path: '/v1/items/previous', body: {} })
})

test('everything else is next', () => {
	const next = { method: 'POST', path: '/v1/items/next', body: {} }
	assert.deepEqual(itemStepRequest('next'), next)
	assert.deepEqual(itemStepRequest(undefined), next)
	assert.deepEqual(itemStepRequest('Previous'), next)
})
