function sundayLockKeyRequest(message) {
	if (message === null || typeof message !== 'object' || message.event !== 'keyDown' || message.action !== 'com.quincyowen.presentation.sundaylock') {
		return null;
	}

	return { path: '/v1/sunday-lock', body: { enabled: message.payload?.settings?.mode !== 'off' } };
}
module.exports = { sundayLockKeyRequest }
