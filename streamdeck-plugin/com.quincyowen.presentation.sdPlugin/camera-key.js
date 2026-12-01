function cameraKeyRequest(message) {
	if (!message || message.event !== 'keyDown' || message.action !== 'com.quincyowen.presentation.camera') {
		return null;
	}

	const settings = message.payload?.settings ?? {};
	if (typeof settings.device !== 'string') {
		return null;
	}

	const device = settings.device.trim();
	if (device === '') {
		return null;
	}

	const label = typeof settings.name === 'string' && settings.name.trim() !== '' ? settings.name.trim() : device;

	return {
		path: '/v1/inputs/live',
		body: {
			kind: 'avFoundation',
			name: label,
			deviceID: device
		}
	};
}
module.exports = { cameraKeyRequest };
