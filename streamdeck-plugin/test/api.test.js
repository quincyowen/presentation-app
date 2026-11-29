const { test } = require('node:test')
const assert = require('node:assert/strict')
const { apiBase } = require('../com.quincyowen.presentation.sdPlugin/api.js')

test('default when unset or not http', () => {
	assert.equal(apiBase(undefined), 'http://127.0.0.1:8742')
	assert.equal(apiBase(''), 'http://127.0.0.1:8742')
	assert.equal(apiBase('studio.local:8742'), 'http://127.0.0.1:8742')
	assert.equal(apiBase('ftp://x.local'), 'http://127.0.0.1:8742')
})

test('keeps http and https URLs without trailing slashes', () => {
	assert.equal(apiBase('http://10.0.0.5:8742/'), 'http://10.0.0.5:8742')
	assert.equal(apiBase(' https://x.local// '), 'https://x.local')
	assert.equal(apiBase('HTTP://Studio.local:9000'), 'HTTP://Studio.local:9000')
})
