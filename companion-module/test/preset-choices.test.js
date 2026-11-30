import { test } from 'node:test'
import assert from 'node:assert/strict'
import { presetChoices } from '../src/preset-choices.js'

test('presets become choices', () => {
	assert.deepEqual(presetChoices({ presets: [{ name: 'Full', builtIn: true }, { name: ' Lyrics only ', builtIn: false }] }), [{ id: 'Full', label: 'Full (built-in)' }, { id: 'Lyrics only', label: 'Lyrics only' }])
})

test('blank and bad entries are skipped', () => {
	assert.deepEqual(presetChoices({ presets: [{ name: '' }, null, { name: 3 }, { name: 'A', builtIn: 'yes' }] }), [{ id: 'A', label: 'A' }])
})

test('missing lists give no choices', () => {
	assert.deepEqual(presetChoices(null), [])
	assert.deepEqual(presetChoices({ presets: {} }), [])
})
