import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import test from 'node:test';

import { abs, readJson, readText, sha256, walkFiles } from './helpers.mjs';

const contract = readJson('config/repo-contract.json');
const agent = contract.agentResources;
const manifest = readJson(agent.manifestPath);
const snapshotDirectory = abs(agent.vendorPath);

test('vendored agent snapshot provenance matches the repository contract', () => {
  assert.equal(manifest.schemaVersion, 1);
  assert.equal(manifest.vendorPath, agent.vendorPath);
  assert.equal(manifest.upstream.repository, `https://github.com/${agent.upstreamRepository}`);
  assert.equal(manifest.upstream.ref, agent.upstreamRef);
  assert.equal(manifest.upstream.commit, agent.upstreamCommit);
  assert.equal(manifest.upstream.sourcePath, agent.sourcePath);
  assert.equal(manifest.upstream.license, 'MIT');
  assert.match(manifest.upstream.commit, /^[0-9a-f]{40}$/);
  assert.match(manifest.vendoredAt, /^\d{4}-\d{2}-\d{2}$/);
  assert.ok(fs.existsSync(abs(agent.skillPath)), 'main SKILL.md path must exist');
});

test('every vendored upstream file is present and matches its recorded SHA-256 and size', () => {
  const actualFiles = walkFiles(snapshotDirectory)
    .map((absolute) => path.relative(snapshotDirectory, absolute).split(path.sep).join('/'))
    .sort();
  const recordedFiles = Object.keys(manifest.files).sort();
  assert.deepEqual(actualFiles, recordedFiles, 'snapshot file set must match agent/UPSTREAM.json exactly');

  const failures = [];
  for (const relative of actualFiles) {
    const data = fs.readFileSync(path.join(snapshotDirectory, ...relative.split('/')));
    const recorded = manifest.files[relative];
    if (data.length !== recorded.bytes) failures.push(`${relative}: size ${data.length} != ${recorded.bytes}`);
    if (sha256(data) !== recorded.sha256) failures.push(`${relative}: SHA-256 differs from manifest`);
  }
  assert.deepEqual(failures, []);
  assert.ok(actualFiles.length >= 50, 'complete upstream skill snapshot is expected');
});

test('skill, upstream license, documentation and every client template are present', () => {
  const required = [
    'AGENTS.md',
    'LICENSE',
    'README.md',
    'README.zh-CN.md',
    'narraleaf-make-game/SKILL.md',
    'narraleaf-make-game/assets/brief-template.md',
    'narraleaf-make-game/references/blueprint-format.md',
    'narraleaf-make-game/references/catalog/README.md',
    'narraleaf-make-game/references/catalog/blueprint-nodes/app.md',
    'narraleaf-make-game/references/catalog/story-commands.md',
    'narraleaf-make-game/references/catalog/widgets.md',
    'narraleaf-make-game/references/story-format.md',
    'narraleaf-make-game/references/verify-and-ship.md',
  ];
  for (const relative of required) {
    assert.ok(manifest.files[relative], `missing required upstream file in manifest: ${relative}`);
    assert.ok(fs.existsSync(path.join(snapshotDirectory, ...relative.split('/'))));
  }

  const license = readText(`${agent.vendorPath}/LICENSE`);
  assert.match(license, /^MIT License/);
  assert.match(license, /Copyright \(c\) 2026 NarraLeaf/);

  const skill = readText(agent.skillPath);
  assert.match(skill, /^---\nname: narraleaf-make-game\n/);
  assert.match(skill, /NarraLeaf Studio/);
});

test('MCP configuration templates cover supported clients and contain only placeholders', () => {
  const expectedFiles = [
    'claude-code.mcp.json',
    'claude-code.sh',
    'claude-desktop-mcp-remote.json',
    'claude-desktop.json',
    'codex.toml',
    'cursor.mcp.json',
    'gemini-settings.json',
    'opencode.json',
  ];
  const configDirectory = abs(`${agent.vendorPath}/mcp-configs`);
  assert.deepEqual(fs.readdirSync(configDirectory).sort(), [...expectedFiles].sort());

  for (const file of expectedFiles) {
    const relative = `${agent.vendorPath}/mcp-configs/${file}`;
    const text = readText(relative);
    if (file.endsWith('.json')) {
      const parsed = JSON.parse(text);
      assert.ok(parsed && typeof parsed === 'object', `${relative} must parse to an object`);
    }
    if (file === 'claude-desktop.json') {
      const parsed = readText(relative);
      assert.ok(parsed.includes('"command": "<STUDIO_EXECUTABLE>"'));
      assert.ok(parsed.includes('"--mcp-stdio"'));
    } else {
      assert.ok(text.includes('<PORT>'), `${file} must keep the <PORT> placeholder`);
      assert.ok(text.includes('<TOKEN>'), `${file} must keep the <TOKEN> placeholder`);
      assert.ok(!text.includes('127.0.0.1:47219'), `${file} must not hardcode a live local endpoint`);
    }
  }

  const claudeDesktop = JSON.parse(readText(`${agent.vendorPath}/mcp-configs/claude-desktop.json`));
  assert.equal(claudeDesktop.mcpServers.narraleaf.command, '<STUDIO_EXECUTABLE>');
  assert.deepEqual(claudeDesktop.mcpServers.narraleaf.args, ['--mcp-stdio']);
});

test('project agent guide explains how to connect, use and synchronize the vendored resources', () => {
  const guide = readText('agent/README.md');
  for (const needle of [
    'narraleaf-make-game/SKILL.md',
    'mcp-configs/claude-code.mcp.json',
    'mcp-configs/claude-desktop.json',
    'mcp-configs/claude-desktop-mcp-remote.json',
    'mcp-configs/codex.toml',
    'mcp-configs/opencode.json',
    'mcp-configs/cursor.mcp.json',
    'mcp-configs/gemini-settings.json',
    '<PORT>',
    '<TOKEN>',
    '<STUDIO_EXECUTABLE>',
    '127.0.0.1',
    'npm test',
    'npm run agent:manifest',
    'UPSTREAM.json',
    'config/repo-contract.json',
    '公开克隆',
  ]) {
    assert.ok(guide.includes(needle), `agent/README.md must mention ${needle}`);
  }
});
