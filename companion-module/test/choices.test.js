import { test } from 'node:test'
import assert from 'node:assert/strict'
import { cueChoices, workspaceChoices } from '../src/choices.js'

test('cue choices', () => {
	assert.deepEqual(cueChoices({ cues: [{ id: 'blackout', name: 'Blackout' }, { id: 'clear-all' }, { name: 'x' }, null] }), [{ id: 'blackout', label: 'Blackout' }, { id: 'clear-all', label: 'clear-all' }])
})

test('workspace choices', () => {
	assert.deepEqual(workspaceChoices({ workspaces: [{ slug: 'sunday', name: 'Sunday' }, { slug: '', name: 'Bad' }, { slug: 'kids', name: '' }] }), [{ id: 'sunday', label: 'Sunday' }, { id: 'kids', label: 'kids' }])
})

test('missing lists give no choices', () => {
	assert.deepEqual(cueChoices(null), [])
	assert.deepEqual(workspaceChoices({ workspaces: 'x' }), [])
})
