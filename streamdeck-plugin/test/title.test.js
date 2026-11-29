const { test } = require('node:test')
const assert = require('node:assert/strict')
const { slideTitle } = require('../com.quincyowen.presentation.sdPlugin/title.js')

test('slide number and section', () => {
	assert.equal(slideTitle({ liveIndex: 2, slideCount: 12, live: { section: 'VERSE 2' } }), '3/12\nVERSE 2')
	assert.equal(slideTitle({ liveIndex: 0, slideCount: 1, live: {} }), '1/1')
	assert.equal(slideTitle({ slideCount: 4 }), '1/4')
})

test('no slides gives an empty title', () => {
	assert.equal(slideTitle({ liveIndex: 0, slideCount: 0 }), '')
	assert.equal(slideTitle({}), '')
	assert.equal(slideTitle(null), '')
	assert.equal(slideTitle(undefined), '')
	assert.equal(slideTitle({ slideCount: '5' }), '')
})
