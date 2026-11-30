const { test } = require('node:test')
const assert = require('node:assert/strict')
const { stageMessageKeyRequest } = require('../com.quincyowen.presentation.sdPlugin/stage-message-key.js')

const key = (text, extra = {}) => ({ event: 'keyDown', action: 'com.quincyowen.presentation.stagemessage', payload: { settings: { text } }, ...extra })

test('a message key sends trimmed text', () => {
	assert.deepEqual(stageMessageKeyRequest(key('  Wrap up  ')), { path: '/v1/stage/message', body: { text: 'Wrap up' } })
	assert.equal(stageMessageKeyRequest(key('a'.repeat(200))).body.text, 'a'.repeat(140))
})

test('blank or missing text gives null', () => {
	assert.equal(stageMessageKeyRequest(key('   ')), null)
	assert.equal(stageMessageKeyRequest({ event: 'keyDown', action: 'com.quincyowen.presentation.stagemessage' }), null)
})

test('other events give null', () => {
	assert.equal(stageMessageKeyRequest(key('Hi', { event: 'keyUp' })), null)
	assert.equal(stageMessageKeyRequest(key('Hi', { action: 'com.quincyowen.presentation.go' })), null)
	assert.equal(stageMessageKeyRequest(null), null)
})
