import { test } from 'node:test'
import assert from 'node:assert/strict'
import { scriptureRequest } from '../src/scripture-request.js'

test('spaces are tidied', () => {
	assert.deepEqual(scriptureRequest('  John   3:16 '), { method: 'POST', path: '/v1/scripture', body: { reference: 'John 3:16' } })
	assert.deepEqual(scriptureRequest('jn\t3 16-18'), { method: 'POST', path: '/v1/scripture', body: { reference: 'jn 3 16-18' } })
})

test('empty or too long returns null', () => {
	assert.equal(scriptureRequest('   '), null)
	assert.equal(scriptureRequest(undefined), null)
	assert.equal(scriptureRequest('a'.repeat(81)), null)
	assert.equal(scriptureRequest('a'.repeat(80)).body.reference.length, 80)
})
