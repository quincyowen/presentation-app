import { test } from 'node:test'
import assert from 'node:assert/strict'
import { formatClock } from '../src/clock.js'

test('positive times round down', () => {
	assert.equal(formatClock(0), '0:00')
	assert.equal(formatClock(5), '0:05')
	assert.equal(formatClock(59.9), '0:59')
	assert.equal(formatClock(60), '1:00')
	assert.equal(formatClock(3600), '60:00')
	assert.equal(formatClock('90'), '1:30')
})

test('negative times round up and get a minus sign', () => {
	assert.equal(formatClock(-0.2), '-0:01')
	assert.equal(formatClock(-61), '-1:01')
	assert.equal(formatClock(-60), '-1:00')
})

test('bad input gives 0:00', () => {
	assert.equal(formatClock('x'), '0:00')
	assert.equal(formatClock(undefined), '0:00')
	assert.equal(formatClock(Infinity), '0:00')
})
