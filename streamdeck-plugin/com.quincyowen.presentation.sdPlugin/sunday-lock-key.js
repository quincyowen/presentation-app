function sundayLockKeyRequest(message) {
	if (message === null || typeof message !== 'object' || message.event !== 'keyDown' || message.action !== 'com.quincyowen.presentation.sundaylock') {
		return null;
	}

	const mode = message.payload?.settings?.mode;

	if (mode === null || mode === undefined || mode === '') {
		return { path: '/v1/sunday-lock', body: { enabled: true } };
	}

	const enabled = Number(mode) === 0 || mode === 'off' ? false : true;

	return { path: '/v1/sunday-lock', body: { enabled: enabled } };
}
module.exports = { sundayLockKeyRequest }
