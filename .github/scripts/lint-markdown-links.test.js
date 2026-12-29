const assert = require('node:assert/strict');
const { execFileSync, spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const test = require('node:test');

function fixture(t) {
    const root = fs.realpathSync(fs.mkdtempSync(path.join(os.tmpdir(), 'link-test-')));
    t.after(() => fs.rmSync(root, { recursive: true, force: true }));
    const env = { ...process.env };
    // Do not let an enclosing hook redirect the temporary repository or index.
    for (const name of Object.keys(env)) if (/^GIT_/i.test(name)) delete env[name];
    env.GIT_CONFIG_NOSYSTEM = '1';
    env.GIT_CONFIG_GLOBAL = path.join(root, 'empty.gitconfig');
    fs.writeFileSync(env.GIT_CONFIG_GLOBAL, '');
    env.GIT_CEILING_DIRECTORIES = root;
    env.NODE_PATH = path.resolve(__dirname, '../../node_modules');
    const cwd = path.join(root, 'checkout');
    const script = '.github/scripts/lint-markdown-links.js';
    const source = fs.readFileSync(path.join(__dirname, 'lint-markdown-links.js'), 'utf8');
    function write(name, text) {
        const file = path.join(cwd, name);
        fs.mkdirSync(path.dirname(file), { recursive: true });
        fs.writeFileSync(file, text);
        return file;
    }
    const git = (...args) => execFileSync('git', args, { cwd, env, stdio: 'pipe' });
    write(script, source);
    git('init', '-q', '--template=');
    function run(args = [], expected = 0, entry = script) {
        const result = spawnSync(process.execPath, [entry, ...args], {
            cwd, env, encoding: 'utf8', timeout: 15000
        });
        assert.ifError(result.error);
        assert.equal(result.status, expected, result.stdout + result.stderr);
        return result.stderr;
    }
    return { root, cwd, script, source, write, git, run };
}

test('hidden, tracked ignored and untracked sources are checked, ignored-only sources are excluded', t => {
    const { run, git, write } = fixture(t);
    write('.gitignore', 'private.md\ntracked.md\n');
    write('private.md', '[private](private-missing.md)');
    write('tracked.md', '[tracked](tracked-missing.md)');
    git('add', '-f', '--', 'tracked.md');
    write('.github/hidden.md', '[hidden](missing-hidden.md)');
    write('new file.md', '[new](missing-new.md)');
    const errors = run([], 1);
    for (const name of ['tracked-missing.md', 'missing-hidden.md', 'missing-new.md']) {
        assert.ok(errors.includes(name), errors);
    }
    assert.doesNotMatch(errors, /private-missing/);
    git('rm', '--cached', '-q', '--', 'tracked.md');
    write('.github/hidden.md', '# Good');
    write('new file.md', '# Good');
    if (process.platform !== 'win32') write('two\nlines.md', '# Good');
    run();
    assert.match(run(['private.md'], 1), /ignored/);
    write('new file.md', '[private](private.md)');
    assert.match(run([], 1), /private\.md.*ignored/);
});

test('explicit sources allow a valid subset and reject missing, outside and incorrectly spelled paths', t => {
    const { root, run, write } = fixture(t);
    const named = write('docs/File Name.md', '# Valid');
    write('unrelated.md', '[bad](missing.md)');
    run(['docs/File Name.md', named]);
    const outside = path.join(root, 'outside.md');
    fs.writeFileSync(outside, '# Private');
    for (const file of [outside, '../outside.md', 'docs/file name.md', 'missing.md', 'wrong.txt']) {
        assert.ok(run(['docs/File Name.md', file], 1).includes(JSON.stringify(file)));
    }
    write('empty.md', '');
    write('broken.md', Buffer.from([0xff]));
    assert.match(run(['empty.md'], 1), /Empty/);
    assert.match(run(['broken.md'], 1), /encoded data/i);
});

test('files, directories, images, references, table links and duplicate headings resolve offline', t => {
    const { run, write } = fixture(t);
    write('docs/My Guide.md', '# *Setup* and `CLI`\n\n# Café\n\n# Café\n');
    write('docs/README.md', '# Overview');
    write('docs/pic(1).png', 'image');
    write('docs/%2E.md', '# Decoded once');
    const body = [
        '# Local',
        '[same](#local) [other](docs/My%20Guide.md#setup-and-cli)',
        '[folder](docs/) [readme](docs/#overview) [fragment][ref]',
        '[encoded](docs/%252E.md) ![image](docs/pic(1).png)',
        '[ref]: <docs/My Guide.md?example#caf%C3%A9-1> "Title"',
        '[outside](https://example.invalid/none) [email](mailto:user@example.invalid)',
        '| Heading |\n| --- |\n| [target](docs/README.md) |',
        '`[inline](absent.md)`\n\n```md\n[example](absent.md)\n```',
        '<!-- [comment](absent.md) -->'
    ].join('\n\n');
    for (const ending of ['\n', '\r', '\r\n']) {
        write('home.md', body.replaceAll('\n', ending));
        run();
        write('home.md', body.replace('docs/README.md', 'docs/Absent.md').replaceAll('\n', ending));
        assert.match(run([], 1), /home\.md":\d+ -> "docs\/Absent\.md"/);
    }
});

test('bad case, headings, escapes, traversal and unsafe aliases fail', t => {
    const { run, write } = fixture(t);
    write('docs/Page.md', '# Title');
    write('bad%', 'Literal percent sign');
    const targets = [
        '#absent', 'docs/Page.md#absent', 'docs/page.md', 'Docs/Page.md', 'docs/Page.md/',
        '../outside.md', '%2e%2e%2foutside.md', 'docs/..%2F../outside.md', '..%5Coutside.md',
        '/outside.md', '%2Foutside.md', 'C:/outside.md', 'C%3A/outside.md',
        'broken%GZ', 'bad%', '%FF', 'docs/Page.md#bad%', 'docs/Page.md%00', '...'
    ];
    write('home.md', targets.map(target => '[bad](' + target + ')').join('\n\n'));
    const errors = run([], 1);
    for (const target of targets) assert.ok(errors.includes(JSON.stringify(target)), errors);
    assert.match(errors, /"bad%": URI malformed/);
    write('home.md', '# Good');
    write('.github/instructions/powershell.instructions.md', '[void](...)');
    run();
    write('.github/instructions/powershell.instructions.md', '[other](...)');
    assert.match(run([], 1), /"\.\.\."/);
});

test('directory links cannot alias sources or targets, including paths with a later parent segment', t => {
    const { root, cwd, run, write, git } = fixture(t);
    const outside = path.join(root, 'outside');
    fs.mkdirSync(outside);
    fs.writeFileSync(path.join(outside, 'page.md'), '[private](do-not-parse)');
    // Keep the indexed names while replacing the real directory.
    write('alias/page.md', '# Placeholder');
    git('add', '--', 'alias/page.md');
    const real = path.join(cwd, 'alias');
    fs.renameSync(real, path.join(root, 'saved'));
    fs.symlinkSync(outside, real, process.platform === 'win32' ? 'junction' : 'dir');
    write('home.md', '[target](alias/page.md#title)\n\n[alias](alias/../home.md)');
    const errors = run(['home.md', 'alias/page.md'], 1);
    assert.match(errors, /alias\/page\.md#title/);
    assert.match(errors, /alias\/\.\.\/home\.md/);
    assert.match(errors, /"alias\/page\.md":/);
    assert.doesNotMatch(errors, /do-not-parse/);
});

test('a file symlink cannot be a selected source or a target', t => {
    const { root, cwd, run, write } = fixture(t);
    const outside = path.join(root, 'outside.md');
    fs.writeFileSync(outside, '[private](do-not-parse)');
    try {
        fs.symlinkSync(outside, path.join(cwd, 'alias.md'), 'file');
    } catch (error) {
        if (!['EPERM', 'EACCES', 'ENOTSUP'].includes(error.code)) throw error;
        t.skip(`File symbolic links are unavailable: ${error.code}`);
        return;
    }
    write('home.md', '[alias](alias.md#title)');
    const errors = run(['home.md', 'alias.md'], 1);
    assert.match(errors, /"alias\.md#title": Symbolic links/);
    assert.match(errors, /"alias\.md": Symbolic links/);
    assert.doesNotMatch(errors, /do-not-parse/);
});

test('both invocation styles require the checkout inventory', t => {
    const { cwd, root, run, write } = fixture(t);
    write('home.md', '# Home');
    fs.renameSync(path.join(cwd, '.git'), path.join(root, 'saved'));
    for (const args of [[], ['home.md']]) {
        assert.match(run(args, 1), /Cannot read Git inventory/);
    }
});

test('a nested export cannot use the parent Git inventory', t => {
    const { run, write, source, script } = fixture(t);
    write('export/' + script, source);
    write('export/doc.md', '# Export');
    assert.match(run([], 1, 'export/' + script), /root of its own Git checkout/);
});

test('the ignored target fixture detects removal of the inventory check', t => {
    const { run, write, source, script } = fixture(t);
    write('.gitignore', 'local.md\n');
    write('local.md', '# Private');
    write('home.md', '[private](local.md)');
    assert.match(run([], 1), /ignored/);
    const mutant = source.replace('!directory && !index.files.has(name)', 'false');
    assert.notEqual(source, mutant);
    write(script, mutant);
    run();
});
