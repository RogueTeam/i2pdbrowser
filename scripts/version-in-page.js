// Puts the version into the start page, the documentation page and the badge of the README.
// There it stands alone between two tags, like <span>1.2.3</span>. Used by the tool that
// raises the version, see package.json.

const VERSION = />\d+\.\d+\.\d+</g;

module.exports = {
  readVersion: text => text.match(VERSION)[0].slice(1, -1),
  writeVersion: (text, version) => text.replace(VERSION, `>${version}<`),
};
