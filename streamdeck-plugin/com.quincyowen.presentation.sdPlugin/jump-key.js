function jumpKeyRequest(message) {
	if (!message || message.event !== 'keyDown' || message.action !== 'com.quincyowen.presentation.jump') {
		return null;
	}

	const settings = message.payload?.settings ?? {};
	const section = String(settings.section ?? '').trim();
	if (section === '') {
		return null;
	}

	const immediate = settings.immediate === true;

	return {
		path: '/v1/transport/jump',
		body: { section, immediate }
	};
}
module.exports = { jumpKeyRequest }
