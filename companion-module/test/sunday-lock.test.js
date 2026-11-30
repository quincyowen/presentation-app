import { test } from 'node:test'
import assert from 'node:assert/strict'
import { sundayLockRequest } from '../src/sunday-lock.js'

test('on values', () => {
	assert.deepEqual(sundayLockRequest(true), { method: 'POST', path: '/v1/sunday-lock', body: { enabled: true } })
	assert.deepEqual(sundayLockRequest(' ON ').body, { enabled: true })
})

test('off values', () => {
	assert.deepEqual(sundayLockRequest(false).body, { enabled: false })
	assert.deepEqual(sundayLockRequest('Off').body, { enabled: false })
})

test('anything else gives null', () => {
	assert.equal(sundayLockRequest('yes'), null)
	assert.equal(sundayLockRequest(1), null)
	assert.equal(sundayLockRequest(), null)
})
