#!/usr/bin/env bun
//MISE description="Update all managed pins in this repository"
//MISE quiet=true

import { status } from "../../tooling/lib/report.ts";

if (Bun.argv.length > 2) {
  console.error("update accepts no arguments. Use update:inputs or a target-specific update task.");
  process.exit(1);
}
const root = process.env.MISE_PROJECT_ROOT;
if (!root) {
  console.error("Run this task through mise in the repository.");
  process.exit(1);
}

// The categories write disjoint files, so they run concurrently. Each child's
// output is buffered and printed whole once it exits, so reports never
// interleave; children keep colour when this task's stdout is a terminal.
const env =
  process.stdout.isTTY && !process.env.NO_COLOR
    ? { ...process.env, FORCE_COLOR: "1" }
    : process.env;
const pending = new Set(["inputs", "apps", "skills"]);
const progress = () => status(`update  ${[...pending].join(", ")}…`);
progress();
const statuses = await Promise.all(
  [...pending].map(async (category) => {
    const child = Bun.spawn(["mise", "run", `update:${category}`], {
      cwd: root,
      env,
      stdin: "ignore",
      stdout: "pipe",
      stderr: "pipe",
    });
    const [stdout, stderr, code] = await Promise.all([
      new Response(child.stdout).text(),
      new Response(child.stderr).text(),
      child.exited,
    ]);
    pending.delete(category);
    status();
    process.stdout.write(stdout);
    process.stderr.write(stderr);
    if (pending.size) progress();
    return code;
  }),
);
process.exitCode = statuses.find((code) => code !== 0) ?? 0;
