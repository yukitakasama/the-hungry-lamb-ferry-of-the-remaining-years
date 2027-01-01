#!/usr/bin/env node
// Rebuild the integrity data in agent/UPSTREAM.json from the vendored snapshot.
// The upstream provenance is taken from config/repo-contract.json so the two
// files cannot drift apart during an intentional NarraLeaf skill update.
import { createHash } from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const readJson = (relativePath) =>
  JSON.parse(fs.readFileSync(path.join(root, relativePath), 'utf8'));
const toPosix = (value) => value.split(path.sep).join('/');

const contract = readJson('config/repo-contract.json');
const agent = contract.agentResources;
const manifestPath = path.join(root, agent.manifestPath);
const manifest = JSON.parse(fs.readFileSync(manifestPath, 'utf8'));
const snapshotDir = path.join(root, agent.vendorPath);

function walk(directory) {
  const files = [];
  for (const entry of fs.readdirSync(directory, { withFileTypes: true })) {
    const absolute = path.join(directory, entry.name);
    if (entry.isDirectory()) {
      files.push(...walk(absolute));
    } else if (entry.isFile()) {
      files.push(absolute);
    } else {
      throw new Error(`Unsupported entry in vendored snapshot: ${absolute}`);
    }
  }
  return files;
}

const files = {};
for (const absolute of walk(snapshotDir).sort()) {
  const relative = toPosix(path.relative(snapshotDir, absolute));
  const data = fs.readFileSync(absolute);
  files[relative] = {
    bytes: data.length,
    sha256: createHash('sha256').update(data).digest('hex'),
  };
}

const repository = agent.upstreamRepository.startsWith('http')
  ? agent.upstreamRepository
  : `https://github.com/${agent.upstreamRepository}`;

const updated = {
  schemaVersion: manifest.schemaVersion ?? 1,
  upstream: {
    repository,
    ref: agent.upstreamRef,
    commit: agent.upstreamCommit,
    sourcePath: agent.sourcePath,
    license: manifest.upstream?.license ?? 'MIT',
  },
  vendoredAt: manifest.vendoredAt,
  vendorPath: agent.vendorPath,
  note: manifest.note,
  files,
};

fs.writeFileSync(manifestPath, `${JSON.stringify(updated, null, 2)}\n`, 'utf8');
console.log(`Updated ${agent.manifestPath}: ${Object.keys(files).length} files`);
