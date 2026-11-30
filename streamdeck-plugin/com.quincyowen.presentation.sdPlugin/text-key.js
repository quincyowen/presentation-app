function layerTextKeyRequest(message) {
	if (!message || message.event !== 'keyDown' || message.action !== 'com.quincyowen.presentation.text') {
		return null;
	}

	const settings = message.payload?.settings || {};
	const layer = settings.layer;
	if (layer !== 'announcements' && layer !== 'overlay' && layer !== 'messages') {
		return null;
	}

	const text = String(settings.text ?? '').trim().slice(0, 200);

	return {
		path: `/v1/layers/${layer}/text`,
		body: { text }
	};
}
module.exports = { layerTextKeyRequest }
