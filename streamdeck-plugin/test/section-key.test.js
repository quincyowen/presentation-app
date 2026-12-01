const { test } = require('node:test')
const assert = require('node:assert/strict')
const { sectionKeyRequest } = require('../com.quincyowen.presentation.sdPlugin/section-key.js')

const key = (section, extra = {}) => ({ event: 'keyDown', action: 'com.quincyowen.presentation.section', payload: { settings: { section } }, ...extra })

test('a section key', () => {
	assert.deepEqual(sectionKeyRequest(key(' Chorus ')), { path: '/v1/go/section', body: { section: 'Chorus' } })
	assert.deepEqual(sectionKeyRequest(key('Verse 2')).body, { section: 'Verse 2' })
})

test('empty or odd sections give null', () => {
	assert.equal(sectionKeyRequest(key('')), null)
	assert.equal(sectionKeyRequest(key(3)), null)
	assert.equal(sectionKeyRequest({ event: 'keyDown', action: 'com.quincyowen.presentation.section' }), null)
})

test('other events give null', () => {
	assert.equal(sectionKeyRequest(key('Chorus', { event: 'keyUp' })), null)
})

test('section key ignores a missing message', () => {
	assert.equal(sectionKeyRequest(undefined), null)
})
