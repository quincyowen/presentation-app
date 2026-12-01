export function cpuVariables(json) {
	if (!json) {
		return { cpu_app: '', cpu_system: '' };
	}

	const cpu_app = (typeof json.processCPU === 'number' && Number.isFinite(json.processCPU) && json.processCPU >= 0)
		? Math.round(json.processCPU) + '%'
		: '';

	const cpu_system = (typeof json.systemCPU === 'number' && Number.isFinite(json.systemCPU) && json.systemCPU >= 0)
		? Math.round(json.systemCPU) + '%'
		: '';

	return { cpu_app, cpu_system };
}
