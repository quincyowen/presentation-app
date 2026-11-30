import { test } from 'node:test'
import assert from 'node:assert/strict'
import { lookRequest, propRequest } from '../src/look-prop.js'

test('lookRequest', () => {
	assert.deepEqual(lookRequest(' Stage '), { method: 'POST', path: '/v1/look', body: { name: 'Stage' } })
	assert.deepEqual(lookRequest(''), { method: 'POST', path: '/v1/look', body: { name: 'Audience' } })
	assert.deepEqual(lookRequest(undefined), { method: 'POST', path: '/v1/look', body: { name: 'Audience' } })
})

test('propRequest', () => {
	assert.deepEqual(propRequest(' Logo bug '), { method: 'POST', path: '/v1/props', body: { name: 'Logo bug' } })
	assert.equal(propRequest('   '), null)
	assert.equal(propRequest(null), null)
})

test('blank or non-string names', () => {
	assert.equal(lookRequest('   ').body.name, 'Audience')
	assert.equal(lookRequest(7).body.name, '7')
	assert.equal(propRequest(7).body.name, '7')
})
