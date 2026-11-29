const { test } = require('node:test')
const assert = require('node:assert/strict')
const { reconnectDelay } = require('../com.quincyowen.presentation.sdPlugin/backoff.js')

test('doubles from 500 ms', () => {
	assert.equal(reconnectDelay(0), 500)
	assert.equal(reconnectDelay(1), 1000)
	assert.equal(reconnectDelay(2), 2000)
	assert.equal(reconnectDelay(5), 16000)
})

test('caps at 30 seconds', () => {
	assert.equal(reconnectDelay(6), 30000)
	assert.equal(reconnectDelay(100), 30000)
})

test('bad counts act like 0', () => {
	assert.equal(reconnectDelay(-2), 500)
	assert.equal(reconnectDelay(undefined), 500)
	assert.equal(reconnectDelay('3'), 4000)
	assert.equal(reconnectDelay(2.7), 2000)
})
