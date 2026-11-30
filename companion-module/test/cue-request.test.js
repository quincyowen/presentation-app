import { test } from 'node:test'
import assert from 'node:assert/strict'
import { fireCueRequest } from '../src/cue-request.js'

test('a cue id becomes a fire request', () => {
	assert.deepEqual(fireCueRequest('Blackout'), { method: 'POST', path: '/v1/cues/blackout/fire', body: {} })
	assert.equal(fireCueRequest(' clear-all ').path, '/v1/cues/clear-all/fire')
})

test('ids with other characters give null', () => {
	assert.equal(fireCueRequest('a/b'), null)
	assert.equal(fireCueRequest('clear all'), null)
})

test('missing or empty gives null', () => {
	assert.equal(fireCueRequest(''), null)
	assert.equal(fireCueRequest(undefined), null)
})
