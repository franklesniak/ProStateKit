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
    // ASCII transport keeps JSON independent of PowerShell's console code page.
    const json = JSON.stringify(document).replace(
      /[^\x00-\x7f]/g,
      (character) => '\\u' + character.charCodeAt(0).toString(16).padStart(4, '0')
    );
    console.log(json);
  } catch (error) {
    console.error(`Cannot read guardrail YAML '${filePath}': ${error.message}`);
    process.exitCode = 1;
  }
}
