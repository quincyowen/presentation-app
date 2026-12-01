const { test } = require('node:test')
const assert = require('node:assert/strict')
const { cameraKeyRequest } = require('../com.quincyowen.presentation.sdPlugin/camera-key.js')

const key = (settings, extra = {}) => ({ event: 'keyDown', action: 'com.quincyowen.presentation.camera', payload: { settings }, ...extra })

test('a camera key', () => {
	assert.deepEqual(cameraKeyRequest(key({ device: ' cam1 ', name: ' Pulpit ' })), { path: '/v1/inputs/live', body: { kind: 'avFoundation', name: 'Pulpit', deviceID: 'cam1' } })
	assert.deepEqual(cameraKeyRequest(key({ device: 'cam2' })).body, { kind: 'avFoundation', name: 'cam2', deviceID: 'cam2' })
	assert.equal(cameraKeyRequest(key({ device: 'cam3', name: 9 })).body.name, 'cam3')
})

test('number or empty devices give null without throwing', () => {
	assert.equal(cameraKeyRequest(key({ device: '' })), null)
	assert.equal(cameraKeyRequest(key({ device: 5 })), null)
	assert.equal(cameraKeyRequest({ event: 'keyDown', action: 'com.quincyowen.presentation.camera' }), null)
})

test('other events give null', () => {
	assert.equal(cameraKeyRequest(key({ device: 'cam1' }, { event: 'keyUp' })), null)
})
