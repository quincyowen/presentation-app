import { test } from 'node:test'
import assert from 'node:assert/strict'
import { liveText } from '../src/live-text.js'

test('lines are joined', () => {
	assert.equal(liveText({ live: { lines: ['Amazing grace', ' how sweet the sound '] } }), 'Amazing grace / how sweet the sound')
	assert.equal(liveText({ live: { lines: ['A', '', 5, null, 'B'] } }), 'A / B')
})

test('long text is cut with an ellipsis', () => {
	assert.equal(liveText({ live: { lines: ['abcdefghij klmnop'] } }, 12), 'abcdefghij…')
	assert.equal(liveText({ live: { lines: ['x'.repeat(70)] } }, 'bad'), 'x'.repeat(59) + '…')
})

test('missing lines give empty text', () => {
	assert.equal(liveText(null), '')
	assert.equal(liveText({ live: { lines: 'x' } }), '')
})
