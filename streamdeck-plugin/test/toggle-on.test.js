const { test } = require('node:test')
const assert = require('node:assert/strict')
const { toggleOn } = require('../com.quincyowen.presentation.sdPlugin/toggle-on.js')

test('reads the matching field', () => {
	assert.equal(toggleOn({ loop: true, vamp: false }, 'com.quincyowen.presentation.loop'), true)
	assert.equal(toggleOn({ loop: true, vamp: false }, 'com.quincyowen.presentation.vamp'), false)
	assert.equal(toggleOn({ immediate: true }, 'com.quincyowen.presentation.immediate'), true)
})

test('only exactly true is on', () => {
	assert.equal(toggleOn({ loop: 'yes' }, 'com.quincyowen.presentation.loop'), false)
})

test('other actions and missing json are off', () => {
	assert.equal(toggleOn({ loop: true }, 'com.quincyowen.presentation.next'), false)
	assert.equal(toggleOn(null, 'com.quincyowen.presentation.loop'), false)
})
