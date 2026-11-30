const { test } = require('node:test')
const assert = require('node:assert/strict')
const { scriptureKeyRequest } = require('../com.quincyowen.presentation.sdPlugin/scripture-key.js')

const key = (reference, extra = {}) => ({ event: 'keyDown', action: 'com.quincyowen.presentation.scripture', payload: { settings: { reference } }, ...extra })

test('a scripture key shows the reference', () => {
	assert.deepEqual(scriptureKeyRequest(key(' John 3:16 ')), { path: '/v1/scripture', body: { reference: 'John 3:16' } })
})

test('blank or missing references give null', () => {
	assert.equal(scriptureKeyRequest(key('  ')), null)
	assert.equal(scriptureKeyRequest({ event: 'keyDown', action: 'com.quincyowen.presentation.scripture' }), null)
})

test('other events give null', () => {
	assert.equal(scriptureKeyRequest(key('jn 3 16', { event: 'keyUp' })), null)
	assert.equal(scriptureKeyRequest(null), null)
})
