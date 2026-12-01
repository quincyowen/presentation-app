export function cameraChoices(json) {
	if (!json || !Array.isArray(json.cameras)) {
		return [];
	}

	const choices = [];
	const seenIds = new Set();

	for (const c of json.cameras) {
		if (typeof c === 'object' && c !== null && typeof c.id === 'string') {
			const id = c.id.trim();
			if (id !== '' && !seenIds.has(id)) {
				seenIds.add(id);
				const label = typeof c.name === 'string' && c.name.trim() !== '' ? c.name.trim() : id;
				choices.push({ id, label });
			}
		}
	}

	return choices;
}
