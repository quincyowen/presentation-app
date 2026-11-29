module.exports = { parseArgs }

function parseArgs(argv) {
	if (argv === undefined) argv = []

	const args = {}
	let key = null

	for (let i = 0; i < argv.length; i++) {
		const value = argv[i]
		if (value.startsWith('-')) {
			if (key !== null) {
				args[key] = ''
			}
			key = value.slice(1)
		} else {
			if (key !== null) {
				args[key] = value
				key = null
			}
		}
	}

	if (key !== null) {
		args[key] = ''
	}

	return args
}
