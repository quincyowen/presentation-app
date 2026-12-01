import { test } from 'node:test'
import assert from 'node:assert/strict'
import { cameraChoices } from '../src/camera-choices.js'

test('cameras become choices', () => {
	assert.deepEqual(cameraChoices({ cameras: [{ id: 'cam1', name: ' FaceTime ' }] }), [{ id: 'cam1', label: 'FaceTime' }])
})

test('an empty or missing name falls back to the id', () => {
	assert.deepEqual(cameraChoices({ cameras: [{ id: ' cam2 ', name: '' }, { id: 'cam3' }, { id: 'cam4', name: 7 }] }), [{ id: 'cam2', label: 'cam2' }, { id: 'cam3', label: 'cam3' }, { id: 'cam4', label: 'cam4' }])
})

test('number ids, nulls and repeats are skipped without throwing', () => {
	assert.deepEqual(cameraChoices({ cameras: [{ id: 'a' }, { id: 'a', name: 'dup' }, { id: 5 }, { name: 'x' }, null, { id: '  ' }] }), [{ id: 'a', label: 'a' }])
	assert.deepEqual(cameraChoices(null), [])
	assert.deepEqual(cameraChoices({ cameras: 'x' }), [])
})
