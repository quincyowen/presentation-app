const { test } = require('node:test')
const assert = require('node:assert/strict')
const { registerMessage, setTitleMessage, parseMessage } = require('../com.quincyowen.presentation.sdPlugin/messages.js')

test('registerMessage', () => {
	assert.equal(registerMessage('registerPlugin', 'ABC'), '{"event":"registerPlugin","uuid":"ABC"}')
})

test('setTitleMessage', () => {
	assert.equal(setTitleMessage('ctx1', '3/12'), '{"event":"setTitle","context":"ctx1","payload":{"title":"3/12","target":0}}')
	assert.equal(setTitleMessage('ctx1', undefined), '{"event":"setTitle","context":"ctx1","payload":{"title":"","target":0}}')
})

test('parseMessage', () => {
	assert.deepEqual(parseMessage('{"event":"keyDown","action":"x"}'), { event: 'keyDown', action: 'x' })
	assert.equal(parseMessage('not json'), null)
	assert.equal(parseMessage('[1,2]'), null)
	assert.equal(parseMessage('null'), null)
	assert.equal(parseMessage('5'), null)
	assert.equal(parseMessage(undefined), null)
})
