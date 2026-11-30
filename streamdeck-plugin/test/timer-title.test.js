const { test } = require('node:test')
const assert = require('node:assert/strict')
const { timerTitle } = require('../com.quincyowen.presentation.sdPlugin/timer-title.js')

test('finds a timer by name ignoring case and spaces', () => {
	assert.equal(timerTitle({ timers: [{ name: 'Walk in', text: '4:00' }, { name: 'Sermon', text: '12:30', overrun: false }] }, ' sermon '), '12:30')
})

test('overrun timers show a plus', () => {
	assert.equal(timerTitle({ timers: [{ name: 'Sermon', text: '-0:42', overrun: true }] }, 'Sermon'), '+0:42')
	assert.equal(timerTitle({ timers: [{ name: 'Sermon', text: '1:05', overrun: true }] }, 'Sermon'), '+1:05')
})

test('missing timers show dashes', () => {
	assert.equal(timerTitle({ timers: [] }, 'Sermon'), '--:--')
	assert.equal(timerTitle(null, 'Sermon'), '--:--')
	assert.equal(timerTitle({ timers: [null, { name: 'Sermon' }] }, 'Sermon'), '')
})

test('timers without a name are skipped and text is a string', () => {
	assert.equal(timerTitle({ timers: [{ text: '1:00' }, { name: 'Sermon', text: 90 }] }, 'Sermon'), '90')
	assert.equal(timerTitle({ timers: [{ name: 'Sermon', text: '1:00' }] }, undefined), '--:--')
})
