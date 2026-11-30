function audioDeviceKeyRequest(message) {
	if (message === null || typeof message !== 'object' || message.event !== 'keyDown' || message.action !== 'com.quincyowen.presentation.audiodevice') {
		return null;
	}

	const id = message.payload?.settings?.id;
	if (id === null || id === undefined || id === '') {
		return null;
	}

	const n = Number(id);
	if (!Number.isInteger(n) || n < 0) {
		return null;
	}

	return { path: '/v1/audio/device', body: { id: n } };
}
module.exports = { audioDeviceKeyRequest }
