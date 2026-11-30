import { test } from 'node:test'
import assert from 'node:assert/strict'
import { previewVariables } from '../src/preview-vars.js'

test('preview title, section and slides left', () => {
	assert.deepEqual(previewVariables({ liveIndex: 2, slideCount: 10, preview: { title: 'Amazing Grace', section: 'Verse 2' } }), { preview_title: 'Amazing Grace', preview_section: 'Verse 2', slides_left: 7 })
})

test('last slide and empty preview', () => {
	assert.deepEqual(previewVariables({ liveIndex: 9, slideCount: 10, preview: {} }), { preview_title: '', preview_section: '', slides_left: 0 })
	assert.equal(previewVariables({ liveIndex: 12, slideCount: 10 }).slides_left, 0)
})

test('missing or bad values', () => {
	assert.deepEqual(previewVariables(null), { preview_title: '', preview_section: '', slides_left: 0 })
	assert.deepEqual(previewVariables({ liveIndex: 'x', slideCount: 3, preview: { title: 5 } }), { preview_title: '', preview_section: '', slides_left: 0 })
	assert.equal(previewVariables({ preview: 'x' }).preview_title, '')
})
