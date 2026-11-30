const { test } = require('node:test')
const assert = require('node:assert/strict')
const { healthTitle } = require('../com.quincyowen.presentation.sdPlugin/health-title.js')

test('dropped frames are summed', () => {
	assert.equal(healthTitle({ outputs: [{ dropped: 2 }, { dropped: '3' }, { dropped: null }, null] }), 'DROP\n5')
})

test('no drops shows OK', () => {
	assert.equal(healthTitle({ outputs: [{ dropped: 0 }, { dropped: -4 }, { dropped: 'x' }] }), 'OK')
	assert.equal(healthTitle({ outputs: [] }), 'OK')
})

test('a missing list shows a question mark', () => {
	assert.equal(healthTitle(null), '?')
	assert.equal(healthTitle({ outputs: 'x' }), '?')
})
