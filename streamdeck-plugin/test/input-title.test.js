const { test } = require('node:test')
const assert = require('node:assert/strict')
const { inputTitle } = require('../com.quincyowen.presentation.sdPlugin/input-title.js')

test('a connected input', () => {
	assert.equal(inputTitle({ input: { name: ' CAM 1 ', connected: true } }), 'CAM 1\nLIVE')
	assert.equal(inputTitle({ input: { name: 'TenLetters', connected: 'yes' } }), 'TenLetters\nLOST')
})

test('long names are cut', () => {
	assert.equal(inputTitle({ input: { name: 'PROPRESENTER (Main)', connected: false } }), 'PROPRESEN…\nLOST')
})

test('no input', () => {
	assert.equal(inputTitle({ input: null }), 'No input')
	assert.equal(inputTitle({ input: { name: '' } }), 'No input')
	assert.equal(inputTitle({ input: { name: 4 } }), 'No input')
	assert.equal(inputTitle({}), 'No input')
	assert.equal(inputTitle(null), '?')
})
