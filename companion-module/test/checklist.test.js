import { test } from 'node:test'
import assert from 'node:assert/strict'
import { checklistSummary } from '../src/checklist.js'

test('counts passed and lists failing titles', () => {
	assert.deepEqual(checklistSummary({ checks: [{ title: 'Outputs', ok: true }, { title: 'Audio', ok: false }, { title: 'NDI' }] }), { passed: 1, total: 3, failing: ['Audio', 'NDI'] })
})

test('missing checks give zeros', () => {
	assert.deepEqual(checklistSummary(null), { passed: 0, total: 0, failing: [] })
	assert.deepEqual(checklistSummary({ checks: 'x' }), { passed: 0, total: 0, failing: [] })
})

test('non-object entries are skipped and missing titles are empty', () => {
	assert.deepEqual(checklistSummary({ checks: [null, 5, { ok: true }] }), { passed: 1, total: 1, failing: [] })
	assert.deepEqual(checklistSummary({ checks: [{ ok: 'true' }] }).failing, [''])
})
