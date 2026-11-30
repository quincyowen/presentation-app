export function cueChoices(json) {
	if (!json || !Array.isArray(json.cues)) {
		return [];
	}
	return json.cues
		.filter(item => item && typeof item === 'object' && item.id && typeof item.id === 'string')
		.map(item => ({
			id: item.id,
			label: item.name && typeof item.name === 'string' ? item.name : item.id
		}));
}
export function workspaceChoices(json) {
	if (!json || !Array.isArray(json.workspaces)) {
		return [];
	}
	return json.workspaces
		.filter(item => item && typeof item === 'object' && item.slug && typeof item.slug === 'string')
		.map(item => ({
			id: item.slug,
			label: item.name && typeof item.name === 'string' ? item.name : item.slug
		}));
}
