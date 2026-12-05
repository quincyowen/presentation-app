import { test } from 'node:test'
import assert from 'node:assert/strict'
import { buildPresets } from '../src/presets.js'

test('next preset shape', () => {
	assert.deepEqual(buildPresets().next, {
		type: 'button',
		category: 'Slides',
		name: 'Next',
		style: { text: 'Next', size: '18', color: 0xffffff, bgcolor: 0x000000 },
		steps: [{ down: [{ actionId: 'next', options: {} }], up: [] }],
		feedbacks: [],
	})
})

test('all presets', () => {
	const presets = buildPresets()
	assert.deepEqual(Object.keys(presets), ['next', 'previous', 'clear_all', 'clear_to_logo', 'toggle_logo'])
	const summary = Object.values(presets).map((p) => [p.category, p.name, p.style.text, p.steps[0].down[0].actionId])
	assert.deepEqual(summary, [
		['Slides', 'Next', 'Next', 'next'],
		['Slides', 'Previous', 'Previous', 'previous'],
		['Clear', 'Clear all', 'Clear all', 'clear_all'],
		['Clear', 'Logo', 'Logo', 'clear_to_logo'],
		['Clear', 'Toggle logo', 'Toggle logo', 'toggle_logo'],
	])
	assert.notEqual(buildPresets().next, buildPresets().next)
})
