import { test } from 'node:test'
import assert from 'node:assert/strict'
import { planningSyncRequest } from '../src/planning-sync.js'

test('an https link becomes a sync request', () => {
	assert.deepEqual(planningSyncRequest(' https://plan.example.org/s/42 '), { method: 'POST', path: '/v1/sources/planning-app/sync', body: { url: 'https://plan.example.org/s/42' } })
	assert.equal(planningSyncRequest('HTTPS://x.org').body.url, 'HTTPS://x.org')
})

test('other schemes or an empty host give null', () => {
	assert.equal(planningSyncRequest('http://x.org'), null)
	assert.equal(planningSyncRequest('https://'), null)
})

test('whitespace inside or missing gives null', () => {
	assert.equal(planningSyncRequest('https://a b.org'), null)
	assert.equal(planningSyncRequest(undefined), null)
})
