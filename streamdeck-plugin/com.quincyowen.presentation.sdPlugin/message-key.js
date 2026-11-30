function messageKeyRequest(message) {
	if (!message || message.event !== 'keyDown' || message.action !== 'com.quincyowen.presentation.message') {
		return null;
	}

	const text = message.payload?.settings?.template;
	if (!text || typeof text !== 'string' || text.trim() === '') {
		return null;
	}

	const trimmedText = text.trim();
	return { path: '/v1/messages', body: { template: trimmedText } };
}
module.exports = { messageKeyRequest }
