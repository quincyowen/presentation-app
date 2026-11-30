const { test } = require('node:test')
const assert = require('node:assert/strict')
const { showAlertMessage, showOkMessage } = require('../com.quincyowen.presentation.sdPlugin/alerts.js')

test('alert and ok messages', () => {
	assert.equal(showAlertMessage('ctx1'), '{"event":"showAlert","context":"ctx1"}')
	assert.equal(showOkMessage('ctx2'), '{"event":"showOk","context":"ctx2"}')
})

test('missing context becomes an empty string', () => {
	assert.equal(showAlertMessage(undefined), '{"event":"showAlert","context":""}')
	assert.equal(showOkMessage(null), '{"event":"showOk","context":""}')
})
