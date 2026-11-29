import { test } from 'node:test'
import assert from 'node:assert/strict'
import { baseURL } from '../src/config.js'

test('defaults', () => {
	assert.equal(baseURL({}), 'http://127.0.0.1:8742')
	assert.equal(baseURL(), 'http://127.0.0.1:8742')
	assert.equal(baseURL({ host: '   ' }), 'http://127.0.0.1:8742')
})

test('host and port', () => {
	assert.equal(baseURL({ host: '10.0.0.5', port: 9000 }), 'http://10.0.0.5:9000')
	assert.equal(baseURL({ host: ' http://studio.local/ ', port: '8742' }), 'http://studio.local:8742')
	assert.equal(baseURL({ host: 'https://x.local', port: 8742 }), 'http://x.local:8742')
})

test('bad ports fall back to 8742', () => {
	for (const port of [0, 70000, 'abc', 80.5, -1, null]) {
		assert.equal(baseURL({ host: 'a.local', port }), 'http://a.local:8742', `port ${port}`)
	}
})
