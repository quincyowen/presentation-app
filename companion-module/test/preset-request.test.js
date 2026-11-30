import { test } from 'node:test'
import assert from 'node:assert/strict'
import { outputPresetRequest } from '../src/preset-request.js'

const ID = '6F9619FF-8B86-D011-B42D-00C04FC964FF'

test('a preset request', () => {
	assert.deepEqual(outputPresetRequest(ID, ' Lyrics only '), { method: 'POST', path: `/v1/outputs/${ID}/preset`, body: { name: 'Lyrics only' } })
})

test('missing or bad ids give null', () => {
	assert.equal(outputPresetRequest(undefined, 'Full'), null)
	assert.equal(outputPresetRequest(null, 'Full'), null)
	assert.equal(outputPresetRequest('main', 'Full'), null)
})

test('blank names give null', () => {
	assert.equal(outputPresetRequest(ID, '  '), null)
	assert.equal(outputPresetRequest(ID, undefined), null)
})
