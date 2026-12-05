export function buildPresets() {
	const createPreset = (category, name, actionId) => ({
		type: 'button',
		category,
		name,
		style: { text: name, size: '18', color: 0xffffff, bgcolor: 0x000000 },
		steps: [{ down: [{ actionId, options: {} }], up: [] }],
		feedbacks: [],
	});

	return {
		next: createPreset('Slides', 'Next', 'next'),
		previous: createPreset('Slides', 'Previous', 'previous'),
		clear_all: createPreset('Clear', 'Clear all', 'clear_all'),
		clear_to_logo: createPreset('Clear', 'Logo', 'clear_to_logo'),
		toggle_logo: createPreset('Clear', 'Toggle logo', 'toggle_logo'),
	};
}
