#!/usr/bin/env node

/**
 * Check local Markdown destinations without fetching or rendering anything.
 * Both whole-project and explicit-file checks need this checkout's Git inventory.
 */
const { execFileSync } = require('node:child_process');
const fs = require('node:fs');
const path = require('node:path');
const { default: GithubSlugger } = require('github-slugger');
const MarkdownIt = require('markdown-it');

const ROOT = fs.realpathSync(path.resolve(__dirname, '../..'));
const utf8 = new TextDecoder('utf-8', { fatal: true, ignoreBOM: true });
const markdown = new MarkdownIt({ html: true });
// Keep malformed percent escapes visible instead of repairing them to %25.
markdown.normalizeLink = (destination) => destination;

function git(...args) {
    try {
        return utf8.decode(execFileSync('git', ['-c', 'core.fsmonitor=false', ...args], {
            cwd: ROOT, maxBuffer: 32 * 1024 * 1024, stdio: ['ignore', 'pipe', 'pipe']
        }));
    } catch (cause) {
        throw new Error('Cannot read Git inventory. Run the link check in a Git checkout.', { cause });
    }
}

function inventory() {
    const top = git('rev-parse', '--show-toplevel').replace(/\r?\n$/, '');
    if (!top || fs.realpathSync(top) !== ROOT) {
        throw new Error('The project must be the root of its own Git checkout.');
    }
    const output = git('ls-files', '-z', '--cached', '--others', '--exclude-standard');
    if (!output.endsWith('\0')) throw new Error('Empty or incomplete Git inventory.');
    const files = new Set(output.slice(0, -1).split('\0'));
    const directories = new Set(['']);
    for (const name of files) {
        if (!name) throw new Error('Invalid empty Git path.');
        for (let i = name.indexOf('/'); i >= 0; i = name.indexOf('/', i + 1)) {
            directories.add(name.slice(0, i));
        }
    }
    return { files, directories };
}

// Validate every component before descending, including prefixes later followed
// by "..". A lexical normalization alone could hide a symlink or an invalid name.
function checkedPath(index, relative) {
    const parts = [];
    const components = relative.split('/');
    for (const [i, part] of components.entries()) {
        if (part === '.' || part === '') continue;
        if (part === '..') {
            if (!parts.pop()) throw new Error('Path escapes the repository.');
            continue;
        }
        if (/[:\\\0]/.test(part)) throw new Error('Invalid local path component.');
        parts.push(part);
        const name = parts.join('/');
        const directory = index.directories.has(name);
        if (!directory && !index.files.has(name)) {
            throw new Error('Missing, ignored or incorrectly cased path.');
        }
        const stat = fs.lstatSync(path.join(ROOT, name));
        if (stat.isSymbolicLink()) throw new Error('Symbolic links are not valid inputs.');
        if (directory ? !stat.isDirectory() : !stat.isFile() || i !== components.length - 1) {
            throw new Error('Expected a regular file or directory.');
        }
    }
    return parts.join('/');
}

function sourceName(index, arg) {
    const filename = arg.split(path.sep).join('/');
    const prefix = ROOT.split(path.sep).join('/') + '/';
    if (!/\.md$/i.test(arg)) throw new Error('Expected a repository Markdown file.');
    if (path.isAbsolute(arg)) {
        if (!filename.startsWith(prefix)) throw new Error('Path escapes the repository.');
        return checkedPath(index, filename.slice(prefix.length));
    }
    const base = path.relative(ROOT, process.cwd()).split(path.sep).join('/');
    return checkedPath(index, base + '/' + filename);
}

function parseDocument(name) {
    const bytes = fs.readFileSync(path.join(ROOT, name));
    const text = utf8.decode(bytes);
    if (!text.trim() || text.includes('\0')) throw new Error('Empty or invalid Markdown input.');
    const tokens = markdown.parse(text, {});
    const slugger = new GithubSlugger();
    const headings = new Set();
    const links = [];
    let line = 1;
    for (const [i, token] of tokens.entries()) {
        // Table cell tokens inherit their containing row's line number.
        if (token.map) line = token.map[0] + 1;
        if (token.type !== 'inline') continue;
        if (tokens[i - 1]?.type === 'heading_open') {
            const title = token.children
                .filter(child => child.type === 'text' || child.type === 'code_inline')
                .map(child => child.content).join('');
            headings.add(slugger.slug(title));
        }
        for (const [j, child] of token.children.entries()) {
            if (child.type !== 'link_open' && child.type !== 'image') continue;
            const url = child.attrGet(child.type === 'image' ? 'src' : 'href');
            // The PowerShell guide shows a [void] cast with an ellipsis argument.
            if (name === '.github/instructions/powershell.instructions.md' && url === '...' &&
                token.children[j + 1]?.content === 'void' && token.children[j + 2]?.type === 'link_close') continue;
            links.push({ url, line });
        }
    }
    return { headings, links };
}

function checkLink(index, document, source, url) {
    if (/^[a-z]:/i.test(url)) throw new Error('Drive paths are not repository links.');
    if (/^[a-z][a-z0-9+.-]*:/i.test(url)) return;
    const [location, ...hash] = url.split('#');
    const target = decodeURIComponent(location.split('?')[0]);
    const fragment = decodeURIComponent(hash.join('#'));
    if (target.startsWith('/')) throw new Error('Expected a repository-relative link.');
    let name = target ? checkedPath(index, path.posix.dirname(source) + '/' + target) : source;
    if (!fragment) return;
    if (index.directories.has(name)) name = checkedPath(index, path.posix.join(name, 'README.md'));
    if (/\.md$/i.test(name) && !document(name).headings.has(fragment)) {
        throw new Error('Missing Markdown heading.');
    }
}

function main(args) {
    const index = inventory();
    const sources = args.length ? args : [...index.files].filter(name => /\.md$/i.test(name)).sort();
    if (!sources.length) throw new Error('No Markdown inputs found.');
    const cache = new Map();
    function document(name) {
        if (!cache.has(name)) cache.set(name, parseDocument(name));
        return cache.get(name);
    }

    for (const arg of sources) {
        try {
            const name = args.length ? sourceName(index, arg) : checkedPath(index, arg);
            for (const { url, line } of document(name).links) {
                try {
                    checkLink(index, document, name, url);
                } catch (error) {
                    console.error('%s:%d -> %s: %s', JSON.stringify(name), line, JSON.stringify(url), error.message);
                    process.exitCode = 1;
                }
            }
        } catch (error) {
            console.error('%s: %s', JSON.stringify(arg), error.message);
            process.exitCode = 1;
        }
    }
    if (!process.exitCode) console.log('Local Markdown links passed in %d file(s).', sources.length);
}

try {
    main(process.argv.slice(2));
} catch (error) {
    console.error(error.message);
    process.exitCode = 1;
}
