import { test } from 'node:test'
import assert from 'node:assert/strict'
import { filledMessageRequest } from '../src/message-request.js'

test('template and string fields', () => {
	assert.deepEqual(filledMessageRequest(' Parent of {child} to the nursery ', { child: 'Ava' }), {
		method: 'POST',
		path: '/v1/messages',
		body: { template: 'Parent of {child} to the nursery', fields: { child: 'Ava' } },
	})
})

test('numbers become strings and other values are dropped', () => {
	assert.deepEqual(filledMessageRequest('Room {n}', { n: 4, ok: true, gone: null, list: ['a'], name: 'x' }).body.fields, { n: '4', name: 'x' })
	assert.deepEqual(filledMessageRequest('Hello', undefined).body.fields, {})
	assert.deepEqual(filledMessageRequest('Hello', 'nope').body.fields, {})
})

test('empty text throws', () => {
	assert.throws(() => filledMessageRequest('   ', {}), /Message text is required/)
	assert.throws(() => filledMessageRequest(undefined), /Message text is required/)
})
