module.exports = {
  '*.{js,jsx,ts,tsx}': ['{{LINT_COMMAND}} --fix', '{{FORMAT_COMMAND}}'],
};
