function propKeyRequest(message) {
	if (!message || message.event !== 'keyDown' || message.action !== 'com.quincyowen.presentation.prop') {
		return null;
	}

	const name = String(message.payload?.settings?.prop || '').trim();
	if (name === '') {
		return null;
	}

	return { path: '/v1/props', body: { name } };
}
module.exports = { propKeyRequest }
