import { test } from 'node:test'
import assert from 'node:assert/strict'
import { clearToLogo, loadDemoService, stageMessage, startTimer, clearTimer, autoAdvance } from '../src/requests.js'

test('clearToLogo and loadDemoService', () => {
	assert.deepEqual(clearToLogo(), { method: 'POST', path: '/v1/clear-to-logo', body: {} })
	assert.deepEqual(loadDemoService(), { method: 'POST', path: '/v1/service/demo', body: {} })
})

test('stageMessage', () => {
	assert.deepEqual(stageMessage('Wrap up'), { method: 'POST', path: '/v1/stage/message', body: { text: 'Wrap up' } })
	assert.deepEqual(stageMessage(undefined), { method: 'POST', path: '/v1/stage/message', body: { text: '' } })
	assert.deepEqual(stageMessage(5), { method: 'POST', path: '/v1/stage/message', body: { text: '5' } })
})

test('startTimer', () => {
	assert.deepEqual(startTimer({ name: ' Sermon ', seconds: 1800, mode: 'countdown' }), {
		method: 'POST',
		path: '/v1/timers',
		body: { name: 'Sermon', mode: 'countdown', seconds: 1800 },
	})
	assert.deepEqual(startTimer({ name: 'Walk in', seconds: '90', mode: 'elapsed' }), {
		method: 'POST',
		path: '/v1/timers',
		body: { name: 'Walk in', mode: 'elapsed', seconds: 90 },
	})
	assert.deepEqual(startTimer({}), { method: 'POST', path: '/v1/timers', body: { name: 'Timer', mode: 'countdown', seconds: 0 } })
	assert.deepEqual(startTimer({ name: 'X', seconds: -5, mode: 'sideways' }), {
		method: 'POST',
		path: '/v1/timers',
		body: { name: 'X', mode: 'countdown', seconds: 0 },
	})
	assert.deepEqual(startTimer({ name: 'X', seconds: 'abc' }).body.seconds, 0)
})

test('clearTimer', () => {
	assert.deepEqual(clearTimer('Walk in'), { method: 'DELETE', path: '/v1/timers/Walk%20in' })
	assert.deepEqual(clearTimer(' Sermon '), { method: 'DELETE', path: '/v1/timers/Sermon' })
	assert.throws(() => clearTimer(''), /Timer name is required/)
	assert.throws(() => clearTimer(undefined), /Timer name is required/)
})

test('autoAdvance', () => {
	assert.deepEqual(autoAdvance(8), { method: 'POST', path: '/v1/auto-advance', body: { seconds: 8 } })
	assert.deepEqual(autoAdvance('2.5'), { method: 'POST', path: '/v1/auto-advance', body: { seconds: 2.5 } })
	assert.deepEqual(autoAdvance(-1), { method: 'POST', path: '/v1/auto-advance', body: { seconds: 0 } })
	assert.deepEqual(autoAdvance('nope'), { method: 'POST', path: '/v1/auto-advance', body: { seconds: 0 } })
})
