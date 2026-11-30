import { test } from 'node:test'
import assert from 'node:assert/strict'
import { displaySummary } from '../src/display-summary.js'

test('displays are counted and labelled', () => {
	assert.deepEqual(displaySummary({ displays: [{ name: 'Built-in', width: 1512, height: 982 }, { name: 'Sanctuary', width: '1920', height: 1080 }] }), { count: 2, label: 'Built-in 1512x982, Sanctuary 1920x1080' })
})

test('bad entries', () => {
	assert.deepEqual(displaySummary({ displays: [{ width: 'x' }, null] }), { count: 1, label: 'Display 0x0' })
	assert.deepEqual(displaySummary({ displays: [{ name: '  ', width: 10, height: 20 }] }), { count: 1, label: 'Display 10x20' })
})

test('missing lists', () => {
	assert.deepEqual(displaySummary(null), { count: 0, label: '' })
	assert.deepEqual(displaySummary({ displays: 'x' }), { count: 0, label: '' })
})

test('non-string display names fall back to Display', () => {
	assert.deepEqual(displaySummary({ displays: [{ name: 7, width: 1, height: 2 }] }), { count: 1, label: 'Display 1x2' })
})
