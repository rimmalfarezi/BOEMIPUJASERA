import {defineConfig,globalIgnores} from 'eslint/config';
import vitals from 'eslint-config-next/core-web-vitals';
import ts from 'eslint-config-next/typescript';
export default defineConfig([...vitals,...ts,{files:['scripts/smoke-native.cjs','scripts/syntax-check.cjs'],rules:{'@typescript-eslint/no-require-imports':'off'}},globalIgnores(['.next/**','next-env.d.ts'])]);
