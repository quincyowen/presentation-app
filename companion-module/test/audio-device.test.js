import { test } from 'node:test'
import assert from 'node:assert/strict'
import { audioDeviceChoices, audioDeviceRequest } from '../src/audio-device.js'

test('device choices', () => {
	assert.deepEqual(audioDeviceChoices({ devices: [{ id: 73, name: 'Built-in Output' }, { id: 81 }, { id: -1, name: 'x' }, { id: '5', name: 'y' }, null] }), [{ id: '73', label: 'Built-in Output' }, { id: '81', label: 'Device 81' }])
	assert.deepEqual(audioDeviceChoices(null), [])
})

test('a device request', () => {
	assert.deepEqual(audioDeviceRequest('73'), { method: 'POST', path: '/v1/audio/device', body: { id: 73 } })
	assert.deepEqual(audioDeviceRequest(0).body, { id: 0 })
})

test('bad ids give null', () => {
	assert.equal(audioDeviceRequest(''), null)
	assert.equal(audioDeviceRequest(1.5), null)
	assert.equal(audioDeviceRequest(-2), null)
	assert.equal(audioDeviceRequest(undefined), null)
})

test('non-string device names fall back to the id', () => {
	assert.deepEqual(audioDeviceChoices({ devices: [{ id: 2, name: 42 }] }), [{ id: '2', label: 'Device 2' }])
})
