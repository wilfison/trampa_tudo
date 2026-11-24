import js from '@eslint/js'
import globals from 'globals'
import { defineConfig } from 'eslint/config'

import prettierConfig from 'eslint-config-prettier'
import prettierPlugin from 'eslint-plugin-prettier'

export default defineConfig([
  { ignores: ['app/assets/builds/', 'node_modules/', 'public/', 'tmp/', 'vendor/'] },
  prettierConfig,
  {
    files: ['**/*.{js,mjs,cjs}'],
    plugins: {
      js,
      prettier: prettierPlugin,
    },
    extends: ['js/recommended'],
    languageOptions: {
      globals: {
        ...globals.browser,

        // Rails/Turbo
        Turbo: 'readonly',

        // Bootstrap
        bootstrap: 'readonly',
      },
    },
    rules: {
      // Integração com o Prettier
      'prettier/prettier': 'error',

      // Console
      'no-console': ['error', { allow: ['warn', 'error'] }],

      // Boas práticas gerais
      'no-unused-vars': ['warn', { argsIgnorePattern: '^_', varsIgnorePattern: '^_' }],
      'no-undef': 'error',
      eqeqeq: ['warn', 'always'],
      'prefer-const': 'warn',
      'no-var': 'warn',
      'no-async-promise-executor': 'warn',
      'no-case-declarations': 'warn',
      'no-cond-assign': 'warn',
    },
  },
  {
    // Scripts de build rodam no Node
    files: ['*.config.{js,mjs,cjs}'],
    languageOptions: { globals: globals.node },
  },
])
