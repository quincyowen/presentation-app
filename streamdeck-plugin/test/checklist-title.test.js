const { test } = require('node:test')
const assert = require('node:assert/strict')
const { checklistTitle } = require('../com.quincyowen.presentation.sdPlugin/checklist-title.js')

test('all clear is Ready', () => {
	assert.equal(checklistTitle({ checks: [{ ok: true }, { ok: true }] }), 'Ready')
})

test('failing checks are counted', () => {
	assert.equal(checklistTitle({ checks: [{ ok: true }, { ok: false }, { ok: 'true' }, null] }), 'Check\n2')
})

test('no checks', () => {
	assert.equal(checklistTitle({ checks: [] }), 'No\nchecks')
	assert.equal(checklistTitle({ checks: [null] }), 'No\nchecks')
	assert.equal(checklistTitle({}), 'No\nchecks')
	assert.equal(checklistTitle(null), '?')
})
