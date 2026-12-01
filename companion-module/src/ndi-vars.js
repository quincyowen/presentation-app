export function ndiVariables(json) {
	let list = json && Array.isArray(json.outputs) ? json.outputs : [];
	let ndi_connections = 0;
	let ndi_unwatched = [];

	for (let entry of list) {
		if (entry && typeof entry === 'object') {
			if (Number.isInteger(entry.connections) && entry.connections >= 0) {
				ndi_connections += entry.connections;
			}
			if ((entry.kind === 'ndiFull' || entry.kind === 'ndiHX3') && 
				typeof entry.name === 'string' && entry.name.trim() !== '' && 
				entry.connections === 0) {
				ndi_unwatched.push(entry.name.trim());
			}
		}
	}

	return { ndi_connections, ndi_unwatched: ndi_unwatched.join(', ') };
}
