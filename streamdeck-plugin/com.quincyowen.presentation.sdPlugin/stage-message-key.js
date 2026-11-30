function stageMessageKeyRequest(message) {
	if (!message || message.event !== 'keyDown' || message.action !== 'com.quincyowen.presentation.stagemessage') {
		return null;
	}

	const text = String(message.payload?.settings?.text || '').trim();
	if (text.length === 0) {
		return null;
	}

	return {
		path: '/v1/stage/message',
		body: { text: text.slice(0, 140) }
	};
}
module.exports = { stageMessageKeyRequest }
