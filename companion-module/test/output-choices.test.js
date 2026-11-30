import { test } from 'node:test'
import assert from 'node:assert/strict'
import { outputChoices } from '../src/output-choices.js'

test('outputs become choices', () => {
	assert.deepEqual(outputChoices({ outputs: [{ id: 'A1', name: ' Main ' }, { id: 'B2', name: '' }] }), [{ id: 'A1', label: 'Main' }, { id: 'B2', label: 'B2' }])
})

test('bad entries are skipped', () => {
	assert.deepEqual(outputChoices({ outputs: [{ name: 'x' }, null, { id: '', name: 'y' }, { id: 5 }] }), [])
})

test('missing lists give no choices', () => {
	assert.deepEqual(outputChoices(null), [])
	assert.deepEqual(outputChoices({ outputs: {} }), [])
})
