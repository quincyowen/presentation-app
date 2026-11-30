const { test } = require('node:test')
const assert = require('node:assert/strict')
const { transportTitle } = require('../com.quincyowen.presentation.sdPlugin/transport-title.js')

test('playing shows the section', () => {
	assert.equal(transportTitle({ playing: true, section: 'Verse 1', queued: '' }), 'Verse 1')
	assert.equal(transportTitle({ playing: true, section: 5 }), 'PLAY')
})

test('queued sections are added', () => {
	assert.equal(transportTitle({ playing: true, section: '', queued: ' Chorus ' }), 'PLAY\n> Chorus')
	assert.equal(transportTitle({ playing: false, section: 'Verse 1', queued: 'Bridge' }), 'STOP\n> Bridge')
})

test('stopped and missing', () => {
	assert.equal(transportTitle({}), 'STOP')
	assert.equal(transportTitle(null), '?')
	assert.equal(transportTitle({ playing: 'yes', section: 'x', queued: 4 }), 'STOP')
})
