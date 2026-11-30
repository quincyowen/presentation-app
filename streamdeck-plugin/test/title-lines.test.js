const { test } = require('node:test')
const assert = require('node:assert/strict')
const { titleLines } = require('../com.quincyowen.presentation.sdPlugin/title-lines.js')

test('words wrap greedily', () => {
	assert.equal(titleLines('Amazing Grace', 8), 'Amazing\nGrace')
	assert.equal(titleLines('Go to the cross', 9), 'Go to the\ncross')
	assert.equal(titleLines('a b c', 'x'), 'a b c')
})

test('long words are cut', () => {
	assert.equal(titleLines('Hallelujah', 4), 'Hall\neluj\nah')
})

test('at most three lines with an ellipsis', () => {
	assert.equal(titleLines('Way Maker Miracle Worker Promise Keeper', 8), 'Way\nMaker\nMiracle…')
	assert.equal(titleLines('  ', 8), '')
	assert.equal(titleLines(undefined), '')
})
