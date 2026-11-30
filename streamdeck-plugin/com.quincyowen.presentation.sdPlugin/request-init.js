function postInit(body) {
	return {
		method: 'POST',
		headers: { 'Content-Type': 'application/json' },
		body: JSON.stringify(body || {})
	};
}
module.exports = { postInit }
