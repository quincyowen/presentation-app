import { test } from 'node:test'
import assert from 'node:assert/strict'
import { totalDropped, droppingOutputs } from '../src/output-health.js'

const json = { outputs: [
	{ name: 'Main', dropped: 0 },
	{ name: 'Lower third', dropped: 3 },
	{ name: 'Stage', dropped: 2 },
	{ name: 'Bad', dropped: 'x' },
] }

test('totalDropped', () => {
	assert.equal(totalDropped(json), 5)
	assert.equal(totalDropped({ outputs: [] }), 0)
	assert.equal(totalDropped(null), 0)
	assert.equal(totalDropped({ outputs: 'x' }), 0)
})

test('droppingOutputs', () => {
	assert.deepEqual(droppingOutputs(json), ['Lower third', 'Stage'])
	assert.deepEqual(droppingOutputs(undefined), [])
	assert.deepEqual(droppingOutputs({ outputs: [null, { dropped: 1 }] }), [''])
})

test('null outputs are skipped in the total', () => {
	assert.equal(totalDropped({ outputs: [null, { dropped: 4 }] }), 4)
})
