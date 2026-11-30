export function audioDeviceChoices(json) {
	if (!json || !Array.isArray(json.devices)) {
		return [];
	}

	return json.devices
		.filter(device => device !== null && Number.isInteger(device.id) && device.id >= 0)
		.map(device => ({
			id: String(device.id),
			label: typeof device.name === 'string' && device.name.trim() !== '' ? device.name : `Device ${device.id}`
		}));
}
export function audioDeviceRequest(id) {
	const n = Number(id);

	if (id === null || id === undefined || id === '' || !Number.isInteger(n) || n < 0) {
		return null;
	}

	return {
		method: 'POST',
		path: '/v1/audio/device',
		body: { id: n }
	};
}
