const { test } = require('node:test')
const assert = require('node:assert/strict')
const { stateMessage } = require('../com.quincyowen.presentation.sdPlugin/key-state.js')

test('on is state 1', () => {
	assert.equal(typeof stateMessage('ctx1', true), 'string')
	assert.deepEqual(JSON.parse(stateMessage('ctx1', true)), { event: 'setState', context: 'ctx1', payload: { state: 1 } })
})

test('anything but true is state 0', () => {
	assert.equal(JSON.parse(stateMessage('ctx1', 'yes')).payload.state, 0)
	assert.equal(JSON.parse(stateMessage('ctx1')).payload.state, 0)
})

test('a missing context gives null', () => {
	assert.equal(stateMessage('', true), null)
	assert.equal(stateMessage(42, true), null)
})
