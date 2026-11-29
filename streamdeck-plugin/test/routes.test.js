const { test } = require('node:test')
const assert = require('node:assert/strict')
const { routes, pathFor } = require('../com.quincyowen.presentation.sdPlugin/routes.js')

test('existing and new routes', () => {
	assert.equal(pathFor('com.quincyowen.presentation.next'), '/v1/next')
	assert.equal(pathFor('com.quincyowen.presentation.previous'), '/v1/previous')
	assert.equal(pathFor('com.quincyowen.presentation.clear'), '/v1/clear')
	assert.equal(pathFor('com.quincyowen.presentation.logo'), '/v1/clear-to-logo')
	assert.equal(pathFor('com.quincyowen.presentation.fade'), '/v1/transport/fade')
	assert.equal(Object.keys(routes).length, 9)
})

test('unknown actions return null', () => {
	assert.equal(pathFor('com.quincyowen.presentation.nope'), null)
	assert.equal(pathFor('toString'), null)
	assert.equal(pathFor('__proto__'), null)
	assert.equal(pathFor(undefined), null)
})
