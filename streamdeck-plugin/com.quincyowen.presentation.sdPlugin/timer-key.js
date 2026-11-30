function timerKeyRequest(message) {
	if (!message || message.event !== 'keyDown' || message.action !== 'com.quincyowen.presentation.timer') {
		return null;
	}

	const settings = message.payload?.settings ?? {};
	const name = String(settings.name ?? '').trim() || 'Timer';
	const minutes = Number(settings.minutes);

	if (!isFinite(minutes) || minutes <= 0) {
		return null;
	}

	return {
		path: '/v1/timers',
		body: {
			name,
			mode: 'countdown',
			seconds: Math.round(minutes * 60)
		}
	};
}
module.exports = { timerKeyRequest };
