import { test } from 'node:test'
import assert from 'node:assert/strict'
import { statusVariables } from '../src/status-vars.js'

const empty = { audio_playing: 'no', stage_message: '', input_name: '', input_connected: 'no' }

test('a full status', () => {
	assert.deepEqual(statusVariables({ audioPlaying: true, stageMessage: ' Wrap up ', input: { name: ' CAM 1 ', connected: true } }), { audio_playing: 'yes', stage_message: 'Wrap up', input_name: 'CAM 1', input_connected: 'yes' })
})

test('odd values give empty variables', () => {
	assert.deepEqual(statusVariables({ audioPlaying: 'true', stageMessage: 5, input: null }), empty)
	assert.deepEqual(statusVariables({ input: { name: 3, connected: 'yes' } }), empty)
})

test('no status gives empty variables', () => {
	assert.deepEqual(statusVariables(null), empty)
	assert.deepEqual(statusVariables(undefined), empty)
})
