import tseslint from 'typescript-eslint'

export default tseslint.config(
	{ ignores: ['com.quincyowen.presentationapp.sdPlugin/bin/**'] },
	...tseslint.configs.recommended,
)
