function maskKeyRequest(message) {
	if (!message || message.event !== 'keyDown' || message.action !== 'com.quincyowen.presentation.mask') {
		return null;
	}

	const settings = message.payload?.settings ?? {};
	const enabled = settings.enabled !== false;
	let inset = 0.08;

	if (settings.inset != null && settings.inset !== '' && Number.isFinite(Number(settings.inset))) {
		inset = Math.max(0, Math.min(0.45, Number(settings.inset)));
	}

	return { path: '/v1/mask', body: { enabled, inset } };
}
module.exports = { maskKeyRequest }
