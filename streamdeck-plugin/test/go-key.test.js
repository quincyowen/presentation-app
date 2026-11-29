const { test } = require('node:test')
const assert = require('node:assert/strict')
const { goKeyRequest } = require('../com.quincyowen.presentation.sdPlugin/go-key.js')

const key = (settings, extra = {}) => ({ event: 'keyDown', action: 'com.quincyowen.presentation.go', payload: { settings }, ...extra })

test('a go key sends its slide number', () => {
	assert.deepEqual(goKeyRequest(key({ slide: 4 })), { path: '/v1/go', body: { slide: 4 } })
	assert.deepEqual(goKeyRequest(key({ slide: '12' })), { path: '/v1/go', body: { slide: 12 } })
	assert.deepEqual(goKeyRequest(key({})), { path: '/v1/go', body: { slide: 0 } })
	assert.deepEqual(goKeyRequest(key({ slide: -1 })), { path: '/v1/go', body: { slide: 0 } })
	assert.deepEqual(goKeyRequest({ event: 'keyDown', action: 'com.quincyowen.presentation.go' }), { path: '/v1/go', body: { slide: 0 } })
})

test('anything else returns null', () => {
	assert.equal(goKeyRequest(key({ slide: 4 }, { event: 'keyUp' })), null)
	assert.equal(goKeyRequest(key({ slide: 4 }, { action: 'com.quincyowen.presentation.next' })), null)
	assert.equal(goKeyRequest(null), null)
	assert.equal(goKeyRequest('keyDown'), null)
})
