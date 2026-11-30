function workspaceKeyRequest(message) {
	if (!message || message.event !== 'keyDown' || message.action !== 'com.quincyowen.presentation.workspace') {
		return null;
	}

	const slug = String(message.payload?.settings?.workspace || '').trim().toLowerCase();
	if (!slug || !/^[a-z0-9-]+$/.test(slug)) {
		return null;
	}

	return { path: `/v1/workspaces/${slug}`, body: {} };
}
module.exports = { workspaceKeyRequest }
