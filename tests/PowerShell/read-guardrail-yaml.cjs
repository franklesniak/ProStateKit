const fs = require('node:fs');
const path = require('node:path');
const yaml = require(path.join(__dirname, '../../node_modules/js-yaml'));

const filePath = process.argv[2];
if (process.argv.length !== 3) {
  console.error('Usage: node read-guardrail-yaml.cjs <yaml-file>');
  process.exitCode = 1;
} else {
  try {
    const document = yaml.load(fs.readFileSync(filePath, 'utf8'));
    if (document === undefined) {
      throw new Error('The YAML document is empty.');
    }
    console.log(JSON.stringify(document));
  } catch (error) {
    console.error(`Cannot read guardrail YAML '${filePath}': ${error.message}`);
    process.exitCode = 1;
  }
}
