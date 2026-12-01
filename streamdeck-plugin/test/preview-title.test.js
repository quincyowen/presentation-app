const { test } = require('node:test')
const assert = require('node:assert/strict')
const { previewTitle } = require('../com.quincyowen.presentation.sdPlugin/preview-title.js')

test('a preview title', () => {
	assert.equal(previewTitle({ preview: { title: ' Amazing Grace ', section: 'V2' } }), 'Amazing G…\nV2')
	assert.equal(previewTitle({ preview: { title: 'Welcome', section: ' ' } }), 'Welcome')
})

test('nothing next is End', () => {
	assert.equal(previewTitle({ preview: null }), 'End')
	assert.equal(previewTitle({ preview: { title: 4 } }), 'End')
	assert.equal(previewTitle({}), 'End')
})

test('no response', () => {
	assert.equal(previewTitle(null), '?')
})
