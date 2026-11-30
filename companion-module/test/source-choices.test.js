import { test } from 'node:test'
import assert from 'node:assert/strict'
import { sourceChoices } from '../src/source-choices.js'

test('names become choices', () => {
	assert.deepEqual(sourceChoices({ sources: [{ name: 'BOOTH (Cam 1)', url: 'x' }, { name: ' BOOTH (Cam 2) ' }] }), [{ id: 'BOOTH (Cam 1)', label: 'BOOTH (Cam 1)' }, { id: 'BOOTH (Cam 2)', label: 'BOOTH (Cam 2)' }])
})

test('duplicates, blanks and bad entries are skipped', () => {
	assert.deepEqual(sourceChoices({ sources: [{ name: 'A' }, { name: 'A' }, { name: '  ' }, null, { name: 7 }] }), [{ id: 'A', label: 'A' }])
})

test('missing lists give no choices', () => {
	assert.deepEqual(sourceChoices(null), [])
	assert.deepEqual(sourceChoices({ sources: 'x' }), [])
})
