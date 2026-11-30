function inputKeyRequest(message) {
	if (!message || message.event !== 'keyDown' || message.action !== 'com.quincyowen.presentation.input') {
		return null;
	}

	const settings = message.payload?.settings ?? {};
	const name = String(settings.source ?? '').trim();
	if (name === '') {
		return null;
	}

	const bandwidth = settings.low === true ? 'lowest' : 'highest';
	return { path: '/v1/inputs/live', body: { kind: 'ndi', name, bandwidth } };
}
module.exports = { inputKeyRequest }
