function audioKeyRequest(message) {
	if (!message || message.event !== 'keyDown' || message.action !== 'com.quincyowen.presentation.audio') {
		return null;
	}

	const mode = message.payload?.settings?.mode;

	if (mode === 'stop') {
		return { path: '/v1/audio/stop', body: {} };
	} else if (mode === 'bed') {
		return { path: '/v1/audio/play', body: { bed: true } };
	} else {
		return { path: '/v1/audio/play', body: { bed: false } };
	}
}
module.exports = { audioKeyRequest }
