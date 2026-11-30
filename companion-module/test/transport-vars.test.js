import { test } from 'node:test'
import assert from 'node:assert/strict'
import { transportExtraVariables } from '../src/transport-vars.js'

test('flags and time', () => {
	assert.deepEqual(transportExtraVariables({ loop: true, vamp: false, immediate: 'yes', seconds: 75.9 }), { track_loop: 'on', track_vamp: 'off', track_immediate: 'off', track_time: '1:15' })
})

test('time is M:SS', () => {
	assert.equal(transportExtraVariables({ seconds: 600 }).track_time, '10:00')
	assert.equal(transportExtraVariables({ seconds: 5 }).track_time, '0:05')
})

test('missing or bad values', () => {
	assert.deepEqual(transportExtraVariables(null), { track_loop: 'off', track_vamp: 'off', track_immediate: 'off', track_time: '0:00' })
	assert.equal(transportExtraVariables({ seconds: -4 }).track_time, '0:00')
	assert.equal(transportExtraVariables({ seconds: 'x' }).track_time, '0:00')
})
