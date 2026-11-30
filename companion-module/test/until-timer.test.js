import { test } from 'node:test'
import assert from 'node:assert/strict'
import { untilTimerRequest } from '../src/until-timer.js'

const now = new Date(2026, 10, 29, 9, 0)

test('a later time today', () => {
	assert.deepEqual(untilTimerRequest('Service', '10:30', now), { method: 'POST', path: '/v1/timers', body: { name: 'Service', mode: 'until', until: new Date(2026, 10, 29, 10, 30).toISOString() } })
	assert.equal(untilTimerRequest('', ' 23:59 ', now).body.name, 'Timer')
})

test('a time that is not later moves to tomorrow', () => {
	assert.equal(untilTimerRequest('x', '9:00', now).body.until, new Date(2026, 10, 30, 9, 0).toISOString())
	assert.equal(untilTimerRequest('x', '08:15', now).body.until, new Date(2026, 10, 30, 8, 15).toISOString())
})

test('bad times give null', () => {
	assert.equal(untilTimerRequest('x', '24:00', now), null)
	assert.equal(untilTimerRequest('x', '7:5', now), null)
	assert.equal(untilTimerRequest('x', 'noon', now), null)
	assert.equal(untilTimerRequest('x', '12:60', now), null)
})
