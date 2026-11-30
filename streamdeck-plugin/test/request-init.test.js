const { test } = require('node:test')
const assert = require('node:assert/strict')
const { postInit } = require('../com.quincyowen.presentation.sdPlugin/request-init.js')

test('JSON POST options', () => {
	assert.deepEqual(postInit({ slide: 3 }), { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: '{"slide":3}' })
	assert.deepEqual(postInit(undefined), { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: '{}' })
	assert.deepEqual(postInit(null).body, '{}')
})

test('each call returns new objects', () => {
	assert.notEqual(postInit({}).headers, postInit({}).headers)
})
