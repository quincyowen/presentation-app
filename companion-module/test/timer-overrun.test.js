import { test } from 'node:test'
import assert from 'node:assert/strict'
import { timerOverrun } from '../src/timer-overrun.js'

test('a matching overrun timer', () => {
	assert.equal(timerOverrun({ timers: [{ name: 'Sermon', overrun: true }] }, ' sermon '), true)
	assert.equal(timerOverrun({ timers: [null, { name: ' Walk In ', overrun: true }] }, 'walk in'), true)
})

test('not overrun or not found', () => {
	assert.equal(timerOverrun({ timers: [{ name: 'Sermon', overrun: false }] }, 'Sermon'), false)
	assert.equal(timerOverrun({ timers: [{ name: 'Walk in', overrun: 'true' }] }, 'Walk in'), false)
	assert.equal(timerOverrun({ timers: [{ name: 'A', overrun: true }] }, 'B'), false)
})

test('bad input gives false', () => {
	assert.equal(timerOverrun(null, 'A'), false)
	assert.equal(timerOverrun({ timers: [{ name: 'A', overrun: true }] }, undefined), false)
	assert.equal(timerOverrun({ timers: [{ name: 'A', overrun: true }] }, '  '), false)
	assert.equal(timerOverrun({ timers: 'x' }, 'A'), false)
})
