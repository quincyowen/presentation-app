export function inputVariables(json) {
	let input = json && json.input ? json.input : {};
	let input_latency_ms = typeof input.latencyMilliseconds === 'number' && Number.isFinite(input.latencyMilliseconds) && input.latencyMilliseconds >= 0 ? Math.round(input.latencyMilliseconds) : '';
	let input_dropped = Number.isInteger(input.dropped) && input.dropped >= 0 ? input.dropped : 0;
	let input_quality = input.bandwidth === 'lowest' ? 'Low' : input.bandwidth === 'highest' ? 'Full' : '';
	return { input_latency_ms, input_dropped, input_quality };
}
