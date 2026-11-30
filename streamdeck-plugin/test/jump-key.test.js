const { test } = require('node:test')
const assert = require('node:assert/strict')
const { jumpKeyRequest } = require('../com.quincyowen.presentation.sdPlugin/jump-key.js')

const key = (settings, extra = {}) => ({ event: 'keyDown', action: 'com.quincyowen.presentation.jump', payload: { settings }, ...extra })

test('a jump key queues a section', () => {
	assert.deepEqual(jumpKeyRequest(key({ section: ' Chorus ', immediate: true })), { path: '/v1/transport/jump', body: { section: 'Chorus', immediate: true } })
	assert.deepEqual(jumpKeyRequest(key({ section: 'Bridge', immediate: 'yes' })).body, { section: 'Bridge', immediate: false })
})

test('blank or missing sections give null', () => {
	assert.equal(jumpKeyRequest(key({ section: '  ' })), null)
	assert.equal(jumpKeyRequest({ event: 'keyDown', action: 'com.quincyowen.presentation.jump' }), null)
})

test('other events give null', () => {
	assert.equal(jumpKeyRequest(key({ section: 'Chorus' }, { event: 'keyUp' })), null)
	assert.equal(jumpKeyRequest(null), null)
})
