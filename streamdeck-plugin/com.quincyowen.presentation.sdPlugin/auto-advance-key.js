function autoAdvanceKeyRequest(message) {
	if (message === null || typeof message !== 'object' || message.event !== 'keyDown' || message.action !== 'com.quincyowen.presentation.autoadvance') {
		return null;
	}

	let seconds = message.payload?.settings?.seconds;
	if (seconds === null || seconds === undefined || seconds === '') {
		seconds = 0;
	} else {
		seconds = Number(seconds);
		if (!Number.isFinite(seconds) || seconds < 0) {
			seconds = 0;
		} else if (seconds > 600) {
			seconds = 600;
		}
	}

	return { path: '/v1/auto-advance', body: { seconds } };
}
module.exports = { autoAdvanceKeyRequest }
