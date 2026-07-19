/** @type {import('jest').Config} */
module.exports = {
  testEnvironment: 'node',
  testMatch: ['**/__tests__/**/*.test.js', '**/*.test.js'],
  collectCoverage: false,
  // For TypeScript: add `preset: 'ts-jest'` and change testMatch to *.test.ts
};
