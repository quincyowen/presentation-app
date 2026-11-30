const { test } = require('node:test')
const assert = require('node:assert/strict')
const { cueKeyRequest } = require('../com.quincyowen.presentation.sdPlugin/cue-key.js')

const key = (cue, extra = {}) => ({ event: 'keyDown', action: 'com.quincyowen.presentation.cue', payload: { settings: { cue } }, ...extra })

test('a cue key fires the cue', () => {
	assert.deepEqual(cueKeyRequest(key(' Blackout ')), { path: '/v1/cues/blackout/fire', body: {} })
	assert.equal(cueKeyRequest(key('clear-lower-third')).path, '/v1/cues/clear-lower-third/fire')
})

test('bad cue ids give null', () => {
	assert.equal(cueKeyRequest(key('clear all')), null)
	assert.equal(cueKeyRequest(key('../x')), null)
	assert.equal(cueKeyRequest({ event: 'keyDown', action: 'com.quincyowen.presentation.cue' }), null)
})

test('other events give null', () => {
	assert.equal(cueKeyRequest(key('blackout', { event: 'keyUp' })), null)
	assert.equal(cueKeyRequest(null), null)
})
