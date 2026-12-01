const { test } = require('node:test')
const assert = require('node:assert/strict')
const { audioTitle } = require('../com.quincyowen.presentation.sdPlugin/audio-title.js')

test('playing audio', () => {
	assert.equal(audioTitle({ audioPlaying: true }), 'Audio\nON')
})

test('stopped or odd values', () => {
	assert.equal(audioTitle({ audioPlaying: false }), 'Audio\nOFF')
	assert.equal(audioTitle({ audioPlaying: 'true' }), 'Audio\nOFF')
	assert.equal(audioTitle({}), 'Audio\nOFF')
})

test('no response', () => {
	assert.equal(audioTitle(null), '?')
	assert.equal(audioTitle(undefined), '?')
})
