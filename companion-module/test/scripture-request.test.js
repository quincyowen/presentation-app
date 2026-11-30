import { test } from 'node:test'
import assert from 'node:assert/strict'
import { scriptureRequest } from '../src/scripture-request.js'

test('a reference is trimmed into a request', () => {
	assert.deepEqual(scriptureRequest('  John 3:16 '), { method: 'POST', path: '/v1/scripture', body: { reference: 'John 3:16' } })
	assert.deepEqual(scriptureRequest(316).body, { reference: '316' })
})

test('missing or blank gives null', () => {
	assert.equal(scriptureRequest(undefined), null)
	assert.equal(scriptureRequest(null), null)
	assert.equal(scriptureRequest('   '), null)
})
