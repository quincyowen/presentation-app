import { test } from 'node:test'
import assert from 'node:assert/strict'
import { switchWorkspaceRequest } from '../src/workspace-request.js'

test('valid slugs', () => {
	assert.deepEqual(switchWorkspaceRequest('sunday-services'), { method: 'POST', path: '/v1/workspaces/sunday-services', body: {} })
	assert.deepEqual(switchWorkspaceRequest(' youth2027 '), { method: 'POST', path: '/v1/workspaces/youth2027', body: {} })
})

test('invalid slugs return null', () => {
	for (const slug of ['', 'Sunday', '../etc', 'a b', 'kids_ministry', 'a'.repeat(49), undefined, 5]) {
		assert.equal(switchWorkspaceRequest(slug), null, String(slug))
	}
	assert.notEqual(switchWorkspaceRequest('a'.repeat(48)), null)
})
