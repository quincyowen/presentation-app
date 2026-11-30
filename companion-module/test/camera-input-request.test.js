import { test } from 'node:test'
import assert from 'node:assert/strict'
import { cameraInputRequest } from '../src/camera-input-request.js'

test('a camera becomes a live input request', () => {
	assert.deepEqual(cameraInputRequest(' cam1 ', ' FaceTime '), { method: 'POST', path: '/v1/inputs/live', body: { kind: 'avFoundation', name: 'FaceTime', deviceID: 'cam1' } })
})

test('the id is the label when there is no name', () => {
	assert.deepEqual(cameraInputRequest('cam2').body, { kind: 'avFoundation', name: 'cam2', deviceID: 'cam2' })
	assert.equal(cameraInputRequest('cam3', 42).body.name, 'cam3')
	assert.equal(cameraInputRequest('cam4', '  ').body.name, 'cam4')
})

test('bad ids give null', () => {
	assert.equal(cameraInputRequest(''), null)
	assert.equal(cameraInputRequest(undefined), null)
	assert.equal(cameraInputRequest(5, 'x'), null)
})
