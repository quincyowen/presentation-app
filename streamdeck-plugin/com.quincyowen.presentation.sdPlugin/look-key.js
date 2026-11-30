function lookKeyRequest(message) {
	if (!message || message.event !== 'keyDown' || message.action !== 'com.quincyowen.presentation.look') {
		return null;
	}

	const name = String(message.payload?.settings?.look || '').trim();
	if (name === '') {
		return null;
	}

	return { path: '/v1/look', body: { name } };
}
module.exports = { lookKeyRequest }
