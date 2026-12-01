function timerClearKeyRequest(message) {
	if (typeof message === 'object' && message !== null && message.event === 'keyDown' && message.action === 'com.quincyowen.presentation.timerclear') {
		const name = message.payload?.settings?.name;
		if (typeof name === 'string' && name.trim() !== '') {
			const trimmedName = name.trim();
			return { method: 'DELETE', path: '/v1/timers/' + encodeURIComponent(trimmedName) };
		}
	}
	return null;
}
module.exports = { timerClearKeyRequest }
