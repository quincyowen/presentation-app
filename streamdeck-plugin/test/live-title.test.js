const { test } = require('node:test')
const assert = require('node:assert/strict')
const { liveTitle } = require('../com.quincyowen.presentation.sdPlugin/live-title.js')

test('a live slide title', () => {
	assert.equal(liveTitle({ live: { title: ' Amazing Grace ', section: 'V1' } }), 'Amazing G…\nV1')
	assert.equal(liveTitle({ live: { title: 'Welcome' } }), 'Welcome')
	assert.equal(liveTitle({ live: { title: 'TenLetters', section: '  ' } }), 'TenLetters')
})

test('nothing live is Clear', () => {
	assert.equal(liveTitle({ live: null }), 'Clear')
	assert.equal(liveTitle({ live: { title: 5 } }), 'Clear')
	assert.equal(liveTitle({}), 'Clear')
})

test('no response is a question mark', () => {
	assert.equal(liveTitle(null), '?')
	assert.equal(liveTitle(undefined), '?')
})
