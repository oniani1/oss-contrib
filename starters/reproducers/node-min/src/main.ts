// Node/TS reproducer starter.
// Copy the suspect code byte-identically from the target repo.
// The driver below exercises the bug and exits non-zero on unexpected behavior.

// ============ BEGIN COPIED CODE ============
// Paste target code here.
// ============ END COPIED CODE ============

async function main(): Promise<void> {
  // Drive the bug. Example:
  //
  // const input = ...;
  // const result = await suspectFunction(input);
  // if (result !== expected) {
  //   console.error(`BUG_REPRODUCED: expected ${expected}, got ${result}`);
  //   process.exit(1);
  // }

  throw new Error("reproduce the bug");
}

main().catch((err) => {
  console.error("BUG_REPRODUCED:", err.message);
  process.exit(1);
});
