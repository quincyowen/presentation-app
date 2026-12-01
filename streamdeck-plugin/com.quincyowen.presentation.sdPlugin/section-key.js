function sectionKeyRequest(message) {
	if (message !== null && typeof message === 'object' && message.event === 'keyDown' && message.action === 'com.quincyowen.presentation.section') {
		const section = message.payload?.settings?.section;
		if (typeof section === 'string' && section.trim() !== '') {
			return { path: '/v1/go/section', body: { section: section.trim() } };
		}
	}
	return null;
}
module.exports = { sectionKeyRequest }
