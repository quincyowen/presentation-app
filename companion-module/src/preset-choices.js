export function presetChoices(json) {
	if (!json || !Array.isArray(json.presets)) {
		return [];
	}

	return json.presets
		.filter(preset => preset && typeof preset.name === 'string' && preset.name.trim() !== '')
		.map(preset => ({
			id: preset.name.trim(),
			label: preset.name.trim() + (preset.builtIn === true ? ' (built-in)' : '')
		}));
}
