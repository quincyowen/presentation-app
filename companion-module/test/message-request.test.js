import { test } from 'node:test'
import assert from 'node:assert/strict'
import { filledMessageRequest } from '../src/message-request.js'

test('template and string fields are sent', () => {
	assert.deepEqual(filledMessageRequest('Car {plate}', { plate: 'ABC 123', n: 4 }), { method: 'POST', path: '/v1/messages', body: { template: 'Car {plate}', fields: { plate: 'ABC 123' } } })
	assert.equal(filledMessageRequest(' Hi ', {}).body.template, 'Hi')
})

test('bad fields become an empty object', () => {
	assert.deepEqual(filledMessageRequest('Hi', null).body.fields, {})
	assert.deepEqual(filledMessageRequest('Hi', ['x']).body.fields, {})
	assert.deepEqual(filledMessageRequest('Hi', 'plate').body.fields, {})
})

test('missing or blank template gives null', () => {
	assert.equal(filledMessageRequest(undefined, {}), null)
	assert.equal(filledMessageRequest('  ', {}), null)
})
