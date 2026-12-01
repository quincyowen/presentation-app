import { test } from 'node:test'
import assert from 'node:assert/strict'
import { inputVariables } from '../src/input-vars.js'

test('a full input', () => {
	assert.deepEqual(inputVariables({ input: { latencyMilliseconds: 41.6, dropped: 3, bandwidth: 'highest' } }), { input_latency_ms: 42, input_dropped: 3, input_quality: 'Full' })
	assert.equal(inputVariables({ input: { latencyMilliseconds: 0, bandwidth: 'lowest' } }).input_latency_ms, 0)
})

test('odd values', () => {
	assert.deepEqual(inputVariables({ input: { latencyMilliseconds: '40', dropped: -1, bandwidth: 'lowest' } }), { input_latency_ms: '', input_dropped: 0, input_quality: 'Low' })
	assert.deepEqual(inputVariables({ input: { latencyMilliseconds: NaN, dropped: 1.5, bandwidth: 'x' } }), { input_latency_ms: '', input_dropped: 0, input_quality: '' })
})

test('no status', () => {
	assert.deepEqual(inputVariables(null), { input_latency_ms: '', input_dropped: 0, input_quality: '' })
	assert.deepEqual(inputVariables({ input: null }), { input_latency_ms: '', input_dropped: 0, input_quality: '' })
})
