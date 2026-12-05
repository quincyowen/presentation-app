import commonjs from '@rollup/plugin-commonjs'
import resolve from '@rollup/plugin-node-resolve'
import typescript from '@rollup/plugin-typescript'

const output = 'com.quincyowen.presentationapp.sdPlugin/bin/plugin.js'

export default {
	input: 'src/plugin.ts',
	output: {
		file: output,
		format: 'cjs',
		inlineDynamicImports: true,
	},
	plugins: [
		typescript({ tsconfig: './tsconfig.build.json' }),
		resolve({ browser: false, exportConditions: ['node', 'import'], preferBuiltins: true }),
		commonjs(),
	],
}
