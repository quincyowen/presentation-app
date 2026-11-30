import { test } from 'node:test'
import assert from 'node:assert/strict'
import { alphaModeRequest } from '../src/alpha-request.js'

const ID = '6F9619FF-8B86-D011-B42D-00C04FC964FF'

test('a UUID output gets an alpha request', () => {
	assert.deepEqual(alphaModeRequest(ID, 'premultiplied'), { method: 'POST', path: `/v1/outputs/${ID}/alpha`, body: { mode: 'premultiplied' } })
	assert.equal(alphaModeRequest(' 6f9619ff-8b86-d011-b42d-00c04fc964ff ', 'straight').path, '/v1/outputs/6f9619ff-8b86-d011-b42d-00c04fc964ff/alpha')
})

test('other modes become straight', () => {
	assert.deepEqual(alphaModeRequest(ID, 'x').body, { mode: 'straight' })
	assert.deepEqual(alphaModeRequest(ID).body, { mode: 'straight' })
})

test('ids that are not UUIDs give null', () => {
	assert.equal(alphaModeRequest('main', 'straight'), null)
	assert.equal(alphaModeRequest('6F9619FF8B86D011B42D00C04FC964FF', 'straight'), null)
	assert.equal(alphaModeRequest(undefined), null)
})
