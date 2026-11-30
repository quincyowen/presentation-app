function scriptureKeyRequest(message) {
	if (!message || message.event !== 'keyDown' || message.action !== 'com.quincyowen.presentation.scripture') {
		return null;
	}

	const reference = message.payload?.settings?.reference;
	if (reference == null || reference === undefined || String(reference).trim() === '') {
		return null;
	}

	return { path: '/v1/scripture', body: { reference: String(reference).trim() } };
}
module.exports = { scriptureKeyRequest }
