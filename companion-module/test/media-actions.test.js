import { test } from 'node:test'
import assert from 'node:assert/strict'
import { listMedia, importMedia, setBackground, toggleLogo } from '../src/media-actions.js'

test('list, import, background, and logo', () => {
	assert.deepEqual(listMedia({ query: 'grace', kind: 'video' }), {
		method: 'GET',
		path: '/v1/media?q=grace&kind=video',
	})
	assert.deepEqual(listMedia({}), { method: 'GET', path: '/v1/media' })
	assert.throws(() => listMedia({ kind: 'poster' }), /kind must be image, video, or audio/)
	assert.deepEqual(importMedia('/tmp/Service', 'media'), {
		method: 'POST',
		path: '/v1/media/import',
		body: { paths: ['/tmp/Service'], role: 'media' },
	})
	assert.throws(() => importMedia(''), /Path is required/)
	assert.deepEqual(setBackground({ id: 'clip', item: 2 }), {
		method: 'POST',
		path: '/v1/media/background',
		body: { id: 'clip', item: 2 },
	})
	assert.deepEqual(setBackground({ id: 'still', slide: 'abc' }), {
		method: 'POST',
		path: '/v1/media/background',
		body: { id: 'still', slide: 'abc' },
	})
	assert.throws(() => setBackground({}), /Media id is required/)
	assert.deepEqual(toggleLogo(), { method: 'POST', path: '/v1/logo/toggle', body: {} })
})
