import { test } from 'node:test'
import assert from 'node:assert/strict'
import { timerVariables } from '../src/timer-vars.js'

test('one text and one overrun variable per timer', () => {
	const json = { timers: [
		{ name: 'Sermon', mode: 'countdown', text: '12:30', overrun: false },
		{ name: 'Walk In!', mode: 'elapsed', text: '-0:05', overrun: true },
	] }
	assert.deepEqual(timerVariables(json), {
		timer_sermon: '12:30',
		timer_sermon_overrun: 'no',
		timer_walk_in: '-0:05',
		timer_walk_in_overrun: 'yes',
	})
})

test('names are reduced to lowercase letters, digits and single underscores', () => {
	assert.deepEqual(timerVariables({ timers: [{ name: '  Pre--Service 2 ', text: '1:00', overrun: false }] }), {
		timer_pre_service_2: '1:00',
		timer_pre_service_2_overrun: 'no',
	})
})

test('bad input gives an empty object and nameless timers are skipped', () => {
	assert.deepEqual(timerVariables(null), {})
	assert.deepEqual(timerVariables({}), {})
	assert.deepEqual(timerVariables({ timers: 'x' }), {})
	assert.deepEqual(timerVariables({ timers: [{ name: '!!!', text: '1:00' }, null, { name: 'A' }] }), { timer_a: '', timer_a_overrun: 'no' })
})

test('timers without a name are skipped', () => {
	assert.deepEqual(timerVariables({ timers: [{ text: '1:00' }, { name: 5, text: '2:00' }] }), { timer_5: '2:00', timer_5_overrun: 'no' })
})
