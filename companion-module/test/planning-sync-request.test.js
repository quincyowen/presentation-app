import { test } from 'node:test'
import assert from 'node:assert/strict'
import { planningSyncRequest } from '../src/planning-sync-request.js'

test('a web link becomes a sync request', () => {
	assert.deepEqual(planningSyncRequest(' https://plans.example.org/s/1 '), { method: 'POST', path: '/v1/sources/planning-app/sync', body: { url: 'https://plans.example.org/s/1' } })
	assert.deepEqual(planningSyncRequest('HTTP://host').body, { url: 'HTTP://host' })
})

test('other links give null', () => {
	assert.equal(planningSyncRequest('ftp://x'), null)
	assert.equal(planningSyncRequest('https://'), null)
	assert.equal(planningSyncRequest('https:///x'), null)
	assert.equal(planningSyncRequest('plans.example.org'), null)
})

test('non-strings give null', () => {
	assert.equal(planningSyncRequest(undefined), null)
	assert.equal(planningSyncRequest(5), null)
})
