const { test } = require('node:test')
const assert = require('node:assert/strict')
const { workspaceKeyRequest } = require('../com.quincyowen.presentation.sdPlugin/workspace-key.js')

const key = (workspace, extra = {}) => ({ event: 'keyDown', action: 'com.quincyowen.presentation.workspace', payload: { settings: { workspace } }, ...extra })

test('a workspace key switches workspace', () => {
	assert.deepEqual(workspaceKeyRequest(key(' Sunday-AM ')), { path: '/v1/workspaces/sunday-am', body: {} })
})

test('bad or missing slugs give null', () => {
	assert.equal(workspaceKeyRequest(key('kids night')), null)
	assert.equal(workspaceKeyRequest(key('../x')), null)
	assert.equal(workspaceKeyRequest({ event: 'keyDown', action: 'com.quincyowen.presentation.workspace' }), null)
})

test('other events give null', () => {
	assert.equal(workspaceKeyRequest(key('sunday', { event: 'keyUp' })), null)
	assert.equal(workspaceKeyRequest(null), null)
})
