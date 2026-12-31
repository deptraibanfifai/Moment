import tseslint from 'typescript-eslint';

export default tseslint.configs.recommendedTypeChecked.concat(
  { ignores: ['src/generated/prisma/**'] },
  {
    files: ['**/*.ts'],
    languageOptions: {
      parserOptions: {
        projectService: true,
        tsconfigRootDir: import.meta.dirname,
      },
    },
  },
);
