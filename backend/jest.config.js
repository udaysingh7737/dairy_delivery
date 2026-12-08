// Tests import the Deno sources in ../supabase/functions/_shared directly.
// @swc/jest only strips types (no type-check), so imports like './time.ts' just work;
// `npm run typecheck` does the type-checking.
module.exports = {
  testEnvironment: 'node',
  // The Deno sources live outside backend/, so tell Jest where the npm packages are.
  modulePaths: ['<rootDir>/node_modules'],
  roots: ['<rootDir>/test'],
  transform: { '^.+\\.ts$': ['@swc/jest', { jsc: { target: 'es2022', parser: { syntax: 'typescript' } } }] },
  testTimeout: 60000,
};
