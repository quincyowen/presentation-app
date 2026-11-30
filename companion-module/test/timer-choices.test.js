import { test } from 'node:test'
import assert from 'node:assert/strict'
import { timerChoices } from '../src/timer-choices.js'

test('timers become choices', () => {
	assert.deepEqual(timerChoices({ timers: [{ name: 'Sermon' }, { name: ' Walk in ' }] }), [{ id: 'Sermon', label: 'Sermon' }, { id: 'Walk in', label: 'Walk in' }])
})

test('duplicates and bad entries are skipped', () => {
	assert.deepEqual(timerChoices({ timers: [{ name: 'A' }, { name: 'A' }, { name: '' }, null, { name: 4 }] }), [{ id: 'A', label: 'A' }])
})

test('missing lists give no choices', () => {
	assert.deepEqual(timerChoices(null), [])
	assert.deepEqual(timerChoices({ timers: 'x' }), [])
})
