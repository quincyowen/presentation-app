const { test } = require('node:test')
const assert = require('node:assert/strict')
const { counterTitle } = require('../com.quincyowen.presentation.sdPlugin/counter-title.js')

test('index and count', () => {
	assert.equal(counterTitle({ liveIndex: 2, slideCount: 12 }), '3/12')
	assert.equal(counterTitle({ liveIndex: '0', slideCount: '5' }), '1/5')
})

test('index is clamped or defaults to the first slide', () => {
	assert.equal(counterTitle({ liveIndex: 20, slideCount: 5 }), '5/5')
	assert.equal(counterTitle({ liveIndex: -2, slideCount: 5 }), '1/5')
	assert.equal(counterTitle({ slideCount: 3 }), '1/3')
})

test('no slides shows dashes', () => {
	assert.equal(counterTitle({ liveIndex: 0, slideCount: 0 }), '--')
	assert.equal(counterTitle({}), '--')
	assert.equal(counterTitle(null), '--')
})
