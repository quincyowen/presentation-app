import { test } from 'node:test'
import assert from 'node:assert/strict'
import { transitionRequest } from '../src/transition.js'

test('valid layer, kind and duration', () => {
	assert.deepEqual(transitionRequest('slide', 'dissolve', 0.5), { method: 'POST', path: '/v1/layers/slide/transition', body: { kind: 'dissolve', duration: 0.5 } })
	assert.deepEqual(transitionRequest('lowerThird', 'wipe', '1.25'), { method: 'POST', path: '/v1/layers/lowerThird/transition', body: { kind: 'wipe', duration: 1.25 } })
})

test('unknown kinds become cut and durations are clamped', () => {
	assert.deepEqual(transitionRequest('slide', 'spin', 2).body, { kind: 'cut', duration: 2 })
	assert.deepEqual(transitionRequest('slide', undefined, 99).body, { kind: 'cut', duration: 10 })
	assert.deepEqual(transitionRequest('slide', 'cut', -3).body, { kind: 'cut', duration: 0 })
	assert.deepEqual(transitionRequest('slide', 'cut', 'abc').body, { kind: 'cut', duration: 0 })
	assert.deepEqual(transitionRequest('slide', 'DISSOLVE', 1).body, { kind: 'cut', duration: 1 })
})

test('unknown layers return null', () => {
	assert.equal(transitionRequest('Slide', 'cut', 1), null)
	assert.equal(transitionRequest('../shutdown', 'cut', 1), null)
	assert.equal(transitionRequest(undefined, 'cut', 1), null)
})
